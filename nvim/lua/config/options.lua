vim.opt.number = true
vim.opt.relativenumber = true

vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true

vim.opt.autoindent = true
vim.opt.smartindent = true

vim.opt.wrap = false

vim.opt.swapfile = false
vim.opt.backup = false
vim.opt.undodir = os.getenv('HOME') .. '/.vim/undodir'
vim.opt.undofile = true

vim.opt.hlsearch = false
vim.opt.smartcase = true
vim.opt.ignorecase = true
vim.opt.incsearch = true
vim.opt.inccommand = 'split'

vim.opt.termguicolors = true

vim.opt.scrolloff = 8
vim.opt.signcolumn = 'yes'
vim.opt.isfname:append('@-@')

vim.opt.updatetime = 50

vim.opt.exrc = true

vim.opt.winborder = 'rounded'

vim.g.mapleader = ' '

-- Ghostty 1.3.x emits the character twice for keys whose xkb base level is a
-- dead key -- on the Belgian layout AltGr+^ ("[") sits on dead_circumflex --
-- because it re-emits the text on key release. Only Neovim asks for release
-- events (`CSI > 3 u` = kitty flags 1+2, see :h tui-csiu), hence `[[` here and
-- nowhere else. Clear flag 2, keep flag 1 (disambiguate escape codes).
-- Fixed in Ghostty 1.4.0 by https://github.com/ghostty-org/ghostty/pull/13861,
-- so this switches itself off from that version on and can then be deleted.
local function ghostty_doubles_dead_level_keys()
    if vim.env.TERM_PROGRAM ~= 'ghostty' and vim.env.TERM ~= 'xterm-ghostty' then
        return false
    end

    -- set by Ghostty's shell integration, e.g. "1.3.1-arch2"
    local major, minor = tostring(vim.env.TERM_PROGRAM_VERSION):match('^(%d+)%.(%d+)')
    if not major then
        return true -- version unknown, assume affected
    end

    major, minor = tonumber(major), tonumber(minor)
    return major < 1 or (major == 1 and minor < 4)
end

if ghostty_doubles_dead_level_keys() then
    vim.api.nvim_create_autocmd({ 'VimEnter', 'VimResume' }, {
        group = vim.api.nvim_create_augroup('ghostty.no_key_release', {}),
        callback = function()
            -- nvim only enables the protocol once the terminal answers its
            -- startup query, so let that land before resetting the flag
            vim.defer_fn(function()
                vim.fn.chansend(vim.v.stderr, '\27[=2;3u')
            end, 100)
        end,
    })
end
