# Omarchy → own NixOS + Hyprland + Quickshell

Goal: a desktop where every file is mine. Nix installs and wires things; Hyprland,
Quickshell and app configs stay plain files in this repo, symlinked by home-manager
(`mkOutOfStoreSymlink`) so they hot-reload without a rebuild. One flake drives
three machines:

- **desktop**: built first, on real hardware (no VM). No fingerprint reader.
- **laptop** (the current Omarchy machine): switched over once the desktop is good. Has a fingerprint reader.
- **mac**: nix-darwin + home-manager.

**Principle: as simple as possible. Keyboard first.** Anything done often has a
key or a launcher entry. The mouse UI is only for the few things that are
naturally visual: Wi-Fi, Bluetooth, audio input/output, and displays (plugging
in a projector). When in doubt, leave it out.

Theme: **Ristretto only**, no switcher. Palette copied once from
`/usr/share/omarchy/themes/ristretto/colors.toml` into `theme/ristretto.toml`
(+ a JSON copy for Quickshell). Apps get hand-written colors from it.

## Order

1. NixOS foundation on the desktop
2. Hyprland, standalone (stopgap tools, no Omarchy)
3. Apps & config (home-manager, shared with Mac)
4. Shell: Quickshell pieces, one at a time
5. Laptop
6. Mac

Why this order: 1–3 give a usable desktop fast with boring off-the-shelf parts.
Step 4 is the long, fun part, and it's safe to do slowly because each piece
replaces a stopgap that already works. The laptop stays on Omarchy until the
desktop is a daily driver. Mac last because it's independent and doesn't block
anything.

---

## 1. NixOS foundation (desktop)

Target layout:

```
flake.nix
hosts/desktop/{default.nix,hardware.nix}
hosts/laptop/{default.nix,hardware.nix}
hosts/mac/default.nix
modules/nixos/   base.nix desktop.nix dev.nix gaming.nix
modules/darwin/
modules/home/    common.nix linux.nix darwin.nix
pkgs/            folio.nix omasnap.nix omaview.nix
```

- [ ] Flake with `nixpkgs` (unstable), `home-manager`, `nix-darwin`, Hyprland flake (Lua config needs a recent Hyprland)
- [ ] Install NixOS on the desktop, `hardware.nix` from `nixos-generate-config`
- [ ] Boot: systemd-boot; later lanzaboote if Secure Boot matters
- [ ] Filesystem: btrfs + zram; decide if snapper is still needed for `/home` (generations cover the system)
- [ ] Kernel: `linuxPackages_latest`, CPU microcode, firmware, fwupd
- [ ] GPU: per host (`hardware.graphics`, Vulkan); ROCm only if local AI stays
- [ ] Networking: NetworkManager, avahi/mDNS, `networking.firewall`
- [ ] Audio: PipeWire + WirePlumber
- [ ] Bluetooth: bluez
- [ ] keyd (`services.keyd`, config from `keyd/`)
- [ ] Login: no display manager: getty autologin → start Hyprland (uwsm) from login shell; the lock screen is the real gate
- [ ] PAM entry for the lock screen (`security.pam.services.<lock>`)
- [ ] Fonts: JetBrains Mono Nerd, Cascadia Mono Nerd, Noto (+ emoji), iA Writer
- [ ] User, sudo, gnome-keyring / libsecret, polkit agent
- [ ] ddcutil (i2c, external monitor brightness). If it's an Apple display, `asdcontrol` instead

## 2. Hyprland, standalone

Rewrite `hyprland/hyprland.lua` without `bootstrap.lua` / `default.hypr.omarchy`.
Keep my existing files (`input`, `looknfeel`, `monitors`, `workspaces`,
`scratchpad`, `autostart`) and replace every `o.*` helper with plain `hl.*`.
`monitors.lua` becomes per host.

- [ ] Bootstrap: env vars, cursors (rose-pine), XDG portal (hyprland + gtk), polkit, clipboard persist
- [ ] Port the bindings I actually use (from `omarchy menu keybindings --print`):
  - [ ] apps: terminal, browser, file manager, 1Password quick access
  - [ ] windows: close (SUPER/ALT+Q), float, split, pop-out, fullscreen, full width, swap/focus/resize, groups
  - [ ] workspaces 1–9 (Belgian AZERTY keycodes), previous (SUPER+TAB), move to monitor
  - [ ] scratchpad (special workspace; no Quake console)
  - [ ] media/brightness/volume keys (wpctl, brightnessctl, playerctl)
  - [ ] screenshot (Omasnap), color picker (hyprpicker)
  - [ ] universal copy/paste/cut (SUPER+C/V/X) if I still want them
  - [ ] keys for the shell: launcher, clipboard, emojis, Wi-Fi / Bluetooth / audio / display popups, lock
- [ ] Look: gaps 4, rounding 8, no gaps/borders on single window, Ristretto colors for borders
- [ ] Idle + night light: hypridle, hyprsunset (config exists). Stay awake: toggle left of the clock
- [ ] Gestures: 3-finger horizontal workspace swipe (laptop)
- [ ] Stopgaps until Quickshell replaces them: waybar, walker, mako, hyprlock, cliphist, nmtui/bluetui/wiremix in a floating terminal, nwg-displays

## 3. Apps & config

- [ ] `modules/home/common.nix` (Linux + Mac): nvim, lazygit, bash + starship, bat, eza, fzf, fd, ripgrep, zoxide, jq/yq, btop, gh, glab, direnv + nix-direnv
- [ ] Languages: per-project devshells (`flake.nix` + `.envrc`), no mise
- [ ] nvim: LSPs as Nix packages (lua-language-server, basedpyright, rust-analyzer, kotlin-lsp, stylua, prettierd, ktlint…); treesitter: parsers via Nix or keep runtime compile (needs cc + tree-sitter CLI)
- [ ] Symlinks for `nvim/`, `lazygit/`, `claude/`, `opencode/`, `bash/`
- [ ] Terminal config (Ghostty) with Ristretto colors
- [ ] GUI apps (see decisions)
- [ ] Omarchy apps I keep, packaged in `pkgs/` from their GitHub repos (MIT) at a **pinned rev**, so they only change when I bump them: Folio, Omasnap, Omaview. Check what they read for theming (probably Omarchy's theme files) and feed them Ristretto
- [ ] Gaming (`modules/nixos/gaming.nix`): Steam + Proton; everything else as non-Steam games (see decisions)
- [ ] GTK/Qt theming: dark, Ristretto accent, cursor
- [ ] Default apps / MIME (`xdg.mimeApps`)

## 4. Shell: Quickshell pieces

Plain files in `quickshell/`, one component per file, one service per data
source (audio, network, bluetooth, battery, hyprland, notifications). Order =
dependency order; each piece retires a stopgap.

**UI: standard bar first, dynamic island later.** Start with a plain bar and
plain popups so everything works early. The end goal is an island in the style
of saneAspect's: a pill in the middle of the top bar that holds Wi-Fi,
Bluetooth and the other status, hidden until opened, and morphs into the
launcher, popups, OSD and notification toasts. Write the popups' content
(network list, device list, …) as components that don't care where they're
shown, so moving them into the island later is a container swap and not a
rewrite. My own build; Dynamite is paid, so look at it for ideas only, no copying.

- [x] 0. Skeleton: `shell.qml`, hot reload, `Theme.qml` singleton from `theme/ristretto.json`
- [x] 1. Services: Hyprland workspaces, PipeWire, battery, network, bluetooth, displays, time
- [x] 2. Bar (retires waybar)
  - workspaces left, clock center, status right (no "what's playing")
  - clock in **one fixed format set in config** (not clickable, no format cycling)
  - status pills: Wi-Fi, Bluetooth, battery (laptop), volume
  - later: tray, notification indicator
- [x] 3. Popup frame: anchored under the bar, keyboard focus, Esc to close
- [x] 4. Popups, the only mouse UI (no separate control center). Open from a pill click or a key; fully keyboard-driven. **Ported from Omarchy's panels** (network, bluetooth, audio, monitor; MIT), with their `omarchy-*` scripts replaced by direct commands, then tweaked:
  - Wi-Fi: pick a network, enter a password
  - Bluetooth: connect/disconnect known devices, pair a new one
  - Audio: pick output **and input** device, mute mic, volume
  - Displays: a bar pill, always shown; mirror / arrange / resolution / scale. Also on the display key (XF86Display). Never opens by itself on plug-in. Later maybe: external only / laptop only
- [x] 5. OSD: volume / brightness
- [x] 6. Notifications (retires mako): toasts + dismiss first; history maybe later. No actions, no DND for now
- [x] 7. **Launcher, Raycast-like** (retires walker + the Omarchy menu). One input, results from providers:
  - [ ] apps
  - [ ] system commands: lock, suspend, reboot, shutdown, logout
  - [ ] calculator (inline result, Enter copies)
  - [ ] capture: screenshot via Omasnap
  - [ ] clipboard history (also its own direct shortcut opening the launcher in that mode)
  - [ ] emojis + icons (Nerd Font glyphs), own direct shortcut too
  - [ ] snippets: text expansions from ~/.local/share/shell/snippets.txt (outside the public repo) (new, didn't have this on Linux)
  - [ ] Wi-Fi / Bluetooth / audio / display commands that open the same popups as the pills
  - [ ] later: actions (Zen little window, Spotify controls, …)
- [x] 8. Lock screen (PAM; fingerprint on the laptop only) (retires hyprlock)
- [ ] 9. **Dynamic island**: a pill in the bar's center with states and morph animation (springs). Status pills move into it (hidden until opened), then popups, OSD, toasts and the launcher move from their own windows into it, one at a time

Not building: keybindings viewer, calendar, world clock, reminders, weather,
background switcher, dock, theme switcher.

## 5. Laptop

- [ ] Back up `/home` and anything only on this machine (game saves, Factorio 2.0.69 + its saves, BFME install, `~/.local/share` data)
- [ ] `hosts/laptop`: hardware, battery/power profiles, touchpad gestures
- [ ] fprintd + PAM for lock screen and sudo
- [ ] Install NixOS from the flake; verify sleep, external monitors/projector, fingerprint
- [ ] Repo cleanup: delete `tmux/`, Omarchy comments in `hyprland/`, `archive/`

## 6. Mac

- [ ] nix-darwin host + home-manager `common.nix`
- [ ] Homebrew module for casks (AeroSpace, Karabiner, GUI apps)
- [ ] Symlink `aerospace/`, `karabiner/`
- [ ] macOS defaults (`system.defaults`) I care about

---

## App decisions

From the quiz (2026-12-04). App → why / what I need from it.

### Keep

| Area | App | Why / what for |
|---|---|---|
| Browser | Zen | Only browser. No Chromium, no web apps |
| Terminal | Ghostty | Main terminal. Hyprland does the tiling, so no tmux |
| Chat / mail | Signal, Slack, Thunderbird | Daily use |
| Media | Spotify, Stremio, mpv | Music, streaming, video files |
| Office | LibreOffice | Occasionally needed |
| PDF | Papers (or zathura) | Need *a* PDF viewer |
| Screenshots | **Omasnap** (pinned, own package) | Better than Satty for capture + annotation |
| Images | **Omaview** (pinned, own package) | Liked it |
| Files | **Folio** (pinned, own package); yazi optional | Already in use on SUPER+SHIFT+F, drag and drop works natively. yazi needs ripdrag/dragon for drag-out |
| Passwords | 1Password + CLI | Quick access on CTRL+SHIFT+SPACE |
| Gaming | Steam (+ Proton) | Hub for **everything**: Steam games (AoE DE, Factorio latest) and non-Steam games below |
| Gaming | Factorio latest (Steam) | Solo |
| Gaming | Factorio 2.0.69 (standalone tarball, non-Steam game in Steam) | Multiplayer with a friend on that version. Must run next to the Steam version, with separate saves |
| Gaming | BFME All-in-One launcher (non-Steam game, Proton) | |
| Gaming | Minecraft (non-Steam game) | Launcher TBD, see open questions |
| Hardware | fprintd (laptop) | Fingerprint for lock screen / sudo |
| Hardware | ddcutil | External monitor brightness (nice to have) |
| Dev | per-project devshells | The Nix way, instead of mise |
| AI | claude-code, codex, opencode | CLI agents |

### Later (not day one)

- Containers (Docker/Podman, lazydocker, gitlab-runner)
- Android Studio, JDK 21, Kotlin
- gcloud, Postgres/MariaDB clients, litecli
- Webcam overlay for screen recording, Loom-style (recording itself is done: ALT+PRINT; Monologue only makes sense combined with this)
- Launcher actions (Zen, Spotify)
- Notification history, bar tray

### Drop

- Chromium and Omarchy web apps
- tmux (delete the config), herdr, Quake console
- fcitx5 and all its input methods (only French / English / Dutch: Belgian layout covers it)
- Typora, OBS, Kdenlive, Inkscape, GIMP (unless a need comes back)
- Belgian eID, Canon printer driver, Thunderbolt/bolt
- Omarchy apps: Omacalc (calculator moves into the launcher), Signed (ask when needed),
  Monologue (see Later), Hype, Omacut, Flowtunes, owe
- Omarchy keybinding viewer, calendar, reminders, background switcher, theme switcher

### Open questions

- Minecraft: the official launcher isn't in nixpkgs. Prism Launcher, or the official one through Proton in Steam?
