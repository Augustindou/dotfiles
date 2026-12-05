// Ported from Omarchy (MIT), github.com/omacom/omarchy, shell/plugins/lock/Service.qml
//
// The lock screen (replaces hyprlock): an ext-session-lock (WlSessionLock)
// with a password PAM flow and, in parallel, a fingerprint PAM flow.
//
// Triggered by `qs ipc call shell lock` (shell.qml): hypridle's lock_cmd runs
// it on logind's Lock signal (idle, before sleep, `loginctl lock-session`),
// and SUPER+CTRL+L runs it directly.
//
// PAM services (NixOS, modules/nixos/desktop.nix):
//   quickshell              the password; must not ask for a fingerprint
//                           itself (fprintAuth = false), or a typed password
//                           waits behind the reader
//   quickshell-fingerprint  pam_fprintd only; optional. Without it, or
//                           without fprintd / an enrolled finger (the
//                           desktop), the lock is password-only.
// No lock is taken while /etc/pam.d/quickshell is missing: a lock nobody can
// open would strand the session.
//
// Kept from Omarchy: the lock sequence (wait for a real screen, then lock),
// both PAM flows and their settle-once handling, the fingerprint probe,
// retries with backoff, reach timeout and resume detection (FingerprintModel).
// Dropped: display blanking / wake (hypridle does DPMS), pausing the reader
// while blank, the stranded-lock recovery, the preview window, wallpaper
// caching and video posters, event logging, the IPC status/preview calls.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland
import qs
import "FingerprintModel.js" as FingerprintModel

Item {
  id: root

  readonly property string passwordPam: "quickshell"
  readonly property string fingerprintPam: "quickshell-fingerprint"
  readonly property string userName: Quickshell.env("USER") || Quickshell.env("LOGNAME")

  property bool lockRequested: false
  property bool authenticatingPassword: false
  property bool fingerprintAuthenticating: false
  property bool passwordPamConfigured: false
  property bool fingerprintConfigured: false
  property int fingerprintUnreachedStreak: 0
  property bool fingerprintAttemptReachedDevice: false
  property bool fingerprintAttemptFastError: false
  property double fingerprintAttemptPromptedAtMs: 0
  property double fingerprintResumedAtMs: 0
  property int fingerprintProbeStreak: 0
  property string enteredPassword: ""
  property string pendingPassword: ""
  property string failureMessage: ""
  property int failedAttempts: 0

  readonly property bool locked: lockRequested || sessionLock.locked || sessionLock.secure
  // A prompt clears the unavailable notice before the attempt finishes.
  readonly property bool fingerprintUnavailable: FingerprintModel.isUnavailable(fingerprintProbeStreak) || (fingerprintConfigured && (!fingerprintAttemptReachedDevice || fingerprintAttemptFastError) && FingerprintModel.isUnavailable(fingerprintUnreachedStreak))

  // Decisions read the lock state afresh rather than through a binding.
  function currentlyLocked() {
    return lockRequested || sessionLock.locked || sessionLock.secure
  }

  function hasRealScreen() {
    var screens = Quickshell.screens || []
    for (var i = 0; i < screens.length; i++) {
      var screen = screens[i]
      if (screen && screen.name && screen.width > 0 && screen.height > 0) return true
    }
    return false
  }

  // Outputs can be briefly absent (resume, hotplug): wait for one, then lock.
  function requestSessionLock() {
    if (!lockRequested || sessionLock.locked || sessionLock.secure) return
    if (!hasRealScreen()) {
      if (!pendingSessionLockTimer.running) pendingSessionLockTimer.start()
      return
    }
    pendingSessionLockTimer.stop()
    sessionLock.locked = true
  }

  // Returns "ok", "missing-pam", or "locked" when already locked.
  function lock() {
    if (!passwordPamConfigured) {
      console.warn("lock: /etc/pam.d/" + passwordPam + " is missing, not locking")
      return "missing-pam"
    }
    if (currentlyLocked()) return "locked"
    resetAuthenticationState()
    lockRequested = true
    requestSessionLock()
    refreshFingerprintStatus()
    return "ok"
  }

  function finishUnlock() {
    if (!currentlyLocked()) return
    lockRequested = false
    pendingSessionLockTimer.stop()
    resetAuthenticationState()
    sessionLock.locked = false
  }

  function resetAuthenticationState() {
    enteredPassword = ""
    pendingPassword = ""
    failureMessage = ""
    failedAttempts = 0
    authenticatingPassword = false
    fingerprintAuthenticating = false
    fingerprintUnreachedStreak = 0
    fingerprintAttemptFastError = false
    fingerprintAttemptPromptedAtMs = 0
    fingerprintResumedAtMs = 0
    fingerprintProbeStreak = 0
    fingerprintRecheckTimer.stop()
    fingerprintRetryTimer.stop()
    fingerprintReachTimer.stop()
    if (passwordPamContext.active) passwordPamContext.abort()
    if (fingerprintPamContext.active) fingerprintPamContext.abort()
  }

  // ---- Password ---------------------------------------------------------------

  function submitPassword(value) {
    var password = String(value || "")
    if (!lockRequested || authenticatingPassword || password.length === 0) return

    pendingPassword = password
    failureMessage = ""
    authenticatingPassword = true

    if (!passwordPamContext.start()) {
      handlePasswordFailure()
      return
    }
    Qt.callLater(respondToPasswordPrompt)
  }

  function respondToPasswordPrompt() {
    if (!authenticatingPassword || !passwordPamContext.active || !passwordPamContext.responseRequired) return
    passwordPamContext.respond(pendingPassword)
  }

  // onError and onCompleted can both fire; settle each attempt once and
  // always clear pendingPassword.
  function handlePasswordFailure() {
    if (!authenticatingPassword) return
    authenticatingPassword = false
    pendingPassword = ""
    if (!lockRequested) return
    enteredPassword = ""
    failedAttempts += 1
    failureMessage = failedAttempts === 1 ? "Wrong password" : "Wrong password (" + failedAttempts + ")"
  }

  PamContext {
    id: passwordPamContext
    config: root.passwordPam
    user: root.userName

    onResponseRequiredChanged: root.respondToPasswordPrompt()
    onPamMessage: root.respondToPasswordPrompt()

    onCompleted: function(result) {
      if (!root.authenticatingPassword) return
      if (!root.lockRequested) {
        root.authenticatingPassword = false
        root.pendingPassword = ""
        return
      }
      if (result === PamResult.Success) {
        root.authenticatingPassword = false
        root.pendingPassword = ""
        root.finishUnlock()
      } else {
        root.handlePasswordFailure()
      }
    }

    onError: function(error) {
      root.handlePasswordFailure()
    }
  }

  FileView {
    path: "/etc/pam.d/" + root.passwordPam
    watchChanges: true
    printErrors: false
    onLoaded: root.passwordPamConfigured = true
    onLoadFailed: root.passwordPamConfigured = false
    onFileChanged: reload()
  }

  // ---- Fingerprint --------------------------------------------------------------

  function refreshFingerprintStatus() {
    if (!fingerprintCheckProc.running) fingerprintCheckProc.running = true
  }

  // Only definitive enrollment results may disable the fingerprint.
  function applyFingerprintProbe(text) {
    var status = FingerprintModel.classifyProbe(text)
    if (status === "unknown") {
      if (fingerprintConfigured) return
      fingerprintProbeStreak += 1
      if (lockRequested) {
        fingerprintRecheckTimer.interval = FingerprintModel.retryDelayMs(fingerprintProbeStreak)
        fingerprintRecheckTimer.restart()
      }
      return
    }
    fingerprintProbeStreak = 0
    fingerprintRecheckTimer.stop()
    fingerprintConfigured = status === "yes"
    if (lockRequested && fingerprintConfigured) {
      // A pending retry already owns the next attempt.
      if (!fingerprintRetryTimer.running) startFingerprint()
    } else if (!fingerprintConfigured) {
      if (fingerprintPamContext.active) fingerprintPamContext.abort()
      settleFingerprintAttempt()
      fingerprintRetryTimer.stop()
    }
  }

  function startFingerprint() {
    if (!lockRequested || !sessionLock.secure || !fingerprintConfigured) return
    if (fingerprintPamContext.active || fingerprintAuthenticating) return

    fingerprintAuthenticating = true
    fingerprintAttemptReachedDevice = false
    fingerprintAttemptFastError = false
    fingerprintAttemptPromptedAtMs = 0
    if (!fingerprintPamContext.start()) {
      // Pace a failed start while checking whether its PAM config was removed.
      settleFingerprintAttempt()
      refreshFingerprintStatus()
      return
    }
    // Bound claims that never prompt.
    fingerprintReachTimer.restart()
  }

  // A prompt proves the claim landed.
  function noteFingerprintReachedDevice() {
    if (fingerprintAttemptReachedDevice) return
    fingerprintAttemptReachedDevice = true
    fingerprintAttemptPromptedAtMs = Date.now()
    fingerprintReachTimer.stop()
  }

  function noteFingerprintResumed() {
    var now = Date.now()
    if (FingerprintModel.inResumeGrace(now, fingerprintResumedAtMs)) return
    fingerprintResumedAtMs = now
    fingerprintUnreachedStreak = 0
  }

  // A suspended PAM conversation may be orphaned by fprintd restarting.
  function restartFingerprintAfterSleep() {
    noteFingerprintResumed()
    if (fingerprintAuthenticating || fingerprintPamContext.active) {
      if (fingerprintPamContext.active) fingerprintPamContext.abort()
      settleFingerprintAttempt()
      return
    }
    if (fingerprintRetryTimer.running) {
      fingerprintRetryTimer.interval = FingerprintModel.MATCH_RETRY_MS
      fingerprintRetryTimer.restart()
    }
  }

  // onError and onCompleted can both fire; settle each attempt once.
  function settleFingerprintAttempt(deviceError) {
    if (!fingerprintAuthenticating) return
    fingerprintAuthenticating = false
    fingerprintReachTimer.stop()
    if (!lockRequested || !fingerprintConfigured) return

    var now = Date.now()
    fingerprintAttemptFastError = !!deviceError && fingerprintAttemptReachedDevice && now - fingerprintAttemptPromptedAtMs < FingerprintModel.FAST_ERROR_MS
    var usableAttempt = fingerprintAttemptReachedDevice && !fingerprintAttemptFastError
    if (!usableAttempt && FingerprintModel.spannedSleep(now - fingerprintSleepWatch.lastTickMs, fingerprintSleepWatch.interval))
      noteFingerprintResumed()

    var inGrace = FingerprintModel.inResumeGrace(now, fingerprintResumedAtMs)
    fingerprintUnreachedStreak = FingerprintModel.nextStreak(fingerprintUnreachedStreak, usableAttempt, inGrace)
    fingerprintRetryTimer.interval = FingerprintModel.retryDelayMs(fingerprintUnreachedStreak)
    fingerprintRetryTimer.restart()
  }

  PamContext {
    id: fingerprintPamContext
    config: root.fingerprintPam
    user: root.userName

    onPamMessage: {
      if (!messageIsError) root.noteFingerprintReachedDevice()
    }

    onCompleted: function(result) {
      if (result === PamResult.Success && root.lockRequested) root.finishUnlock()
      else root.settleFingerprintAttempt(result === PamResult.Error)
    }

    onError: function(error) {
      root.settleFingerprintAttempt(true)
    }
  }

  // Keep fprintd errors distinguishable from an explicit empty enrollment.
  // "no" without the PAM service or fprintd (the desktop).
  Process {
    id: fingerprintCheckProc
    command: ["sh", "-c", "if [ -e /etc/pam.d/" + root.fingerprintPam + " ] && command -v fprintd-list >/dev/null 2>&1; then LC_ALL=C fprintd-list \"$USER\" 2>&1; else echo no; fi"]
    stdout: StdioCollector { id: fingerprintCheckStdout; waitForEnd: true }
    onExited: root.applyFingerprintProbe(fingerprintCheckStdout.text)
  }

  Timer {
    id: fingerprintRecheckTimer
    interval: FingerprintModel.ERROR_RETRY_BASE_MS
    onTriggered: root.refreshFingerprintStatus()
  }

  Timer {
    id: fingerprintRetryTimer
    interval: FingerprintModel.MATCH_RETRY_MS
    onTriggered: root.startFingerprint()
  }

  Timer {
    id: fingerprintReachTimer
    interval: FingerprintModel.REACH_TIMEOUT_MS
    onTriggered: {
      if (fingerprintPamContext.active) fingerprintPamContext.abort()
      root.settleFingerprintAttempt()
    }
  }

  // Timers stand still through a suspend, so the first tick after a resume
  // sees the wall clock jump.
  Timer {
    id: fingerprintSleepWatch
    interval: 1000
    repeat: true
    running: root.lockRequested && root.fingerprintConfigured
    property double lastTickMs: Date.now()
    onRunningChanged: lastTickMs = Date.now()
    onTriggered: {
      var now = Date.now()
      var slept = FingerprintModel.spannedSleep(now - lastTickMs, interval)
      lastTickMs = now
      if (slept) root.restartFingerprintAfterSleep()
    }
  }

  // ---- The lock ---------------------------------------------------------------

  Timer {
    id: pendingSessionLockTimer
    interval: 100
    repeat: true
    onTriggered: root.requestSessionLock()
  }

  Connections {
    target: Quickshell
    function onScreensChanged() { root.requestSessionLock() }
  }

  WlSessionLock {
    id: sessionLock
    locked: false

    onSecureStateChanged: {
      if (secure) {
        pendingSessionLockTimer.stop()
        root.startFingerprint()
      }
    }

    onLockStateChanged: {
      if (locked) pendingSessionLockTimer.stop()
      // Unlocked from elsewhere (the compositor): forget the attempt.
      if (!locked && root.lockRequested) {
        root.lockRequested = false
        pendingSessionLockTimer.stop()
        root.resetAuthenticationState()
      }
    }

    WlSessionLockSurface {
      color: Theme.darkerBackground

      LockView {
        anchors.fill: parent
        fingerprintConfigured: root.fingerprintConfigured || root.fingerprintUnavailable
        fingerprintUnavailable: root.fingerprintUnavailable
        authenticatingPassword: root.authenticatingPassword
        failureMessage: root.failureMessage
        failedAttempts: root.failedAttempts
        inputEnabled: root.lockRequested
        passwordText: root.enteredPassword
        onPasswordTextEdited: function(password) { root.enteredPassword = password }
        onSubmitPassword: function(password) { root.submitPassword(password) }
        onClearFailureRequested: root.failureMessage = ""
      }
    }
  }

  Component.onCompleted: refreshFingerprintStatus()
}
