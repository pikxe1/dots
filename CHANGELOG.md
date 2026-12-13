# Changelog

## Unreleased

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
