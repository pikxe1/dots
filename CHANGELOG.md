# Changelog

## Surround Selection Changes, Branch: Feature/Improve-Surround-Operation

- **Surround selections** — In Visual mode, press `Space`, then `s`, then `(`, `[`, `{`, `"` or `'` to wrap the selection. In Select mode, type the delimiter directly. Each cursor wraps its own selection.

### Shortcut changes and side effects

- Visual mode keeps its native punctuation commands. During a native snippet session, typing a delimiter replaces the selected placeholder.
- Linewise wrapping preserves indentation. Blockwise wrapping skips rows with no selected text and respects `$` on lines of different lengths.

### File changes

- `nvim/lua/keymaps.lua` loads the surround module.
- `nvim/lua/surround.lua` defines the mappings and native Neovim operator.
- `nvim/tests/surround.lua` adds headless regression tests.

## Neovim 0.13 Changes, Branch: Feature/Neovim-0.13-updates

- **Multicursor editing** — Select a whole word and press `Ctrl+D` to add the next case-sensitive match. Type to replace all selected matches or use Backspace/Delete to remove them. In Normal mode, `Ctrl+Alt+↑/↓` adds cursors vertically, `Alt+click` toggles positions, and `Esc` clears extra cursors.

### Shortcut changes and side effects

- `Ctrl+D` updates the search register when adding matches. Without a selection, it warns and replaces Normal-mode half-page scrolling and Insert-mode outdent.
- Quotes and opening brackets replace `Ctrl+D` matches. They still surround ordinary selections.
- If a saved-file diff is open, `Esc` closes it first. Press `Esc` again to clear extra cursors.

### File changes

- `nvim/init.lua` loads the multicursor module.
- `nvim/lua/multicursor.lua` adds occurrence selection, cursor placement, and a statusline cursor count.
- `nvim/lua/keymaps.lua` handles replacement and cursor cleanup.
- `nvim/lua/autocmds.lua` switches to `vim.hl.hl_op` to avoid a deprecation warning while keeping the 150 ms yank highlight.
