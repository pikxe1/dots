if vim.fn.exists("+follow") == 0 then
    return
end

local map = vim.keymap.set

-- Q pins the old position and disables follow. Re-enable it after moving
-- the primary cursor so subsequent motions apply to the entire group.
map("n", "<C-M-Up>", "1Qk1q=", { desc = "Add cursor above" })
map("n", "<C-M-Down>", "1Qj1q=", { desc = "Add cursor below" })

local cursors = vim.api.nvim_create_namespace("nvim.multicursor")

local function first_cursor()
    return vim.api.nvim_buf_get_extmarks(0, cursors, 0, -1, { limit = 1 })[1]
end

local function primary_pinned()
    local row, col = unpack(vim.api.nvim_win_get_cursor(0))
    local pos = { row - 1, col }
    return vim.api.nvim_buf_get_extmarks(0, cursors, pos, pos, { limit = 1 })[1] ~= nil
end

-- Let native Ctrl+click resolve the mouse position and toggle the mark.
-- Treat rapid clicks as toggles too, so a double-click won't select a word.
map("n", { "<M-LeftMouse>", "<2-M-LeftMouse>", "<3-M-LeftMouse>", "<4-M-LeftMouse>" }, function()
    -- Preserve an independent primary in a group started with the keyboard.
    local align = (not first_cursor() or primary_pinned()) and "<Plug>(align-click-cursor)" or ""
    -- A toggle can leave the primary stationary, so Neovim may skip the status redraw.
    return "<C-LeftMouse>" .. align .. "<Cmd>redrawstatus<CR>"
end, { expr = true, desc = "Toggle cursor at click" })

map("n", "<Plug>(align-click-cursor)", function()
    local first = first_cursor()
    if first and not primary_pinned() then
        vim.api.nvim_win_set_cursor(0, { first[2] + 1, first[3] })
    end
end)

-- Select mode only replaces the primary match on this build. Keep the
-- Visual selections and turn the first text input into one native change.
local input = vim.api.nvim_create_namespace("config.occurrence_input")
local replace = "<Plug>(replace-occurrences)"
map("x", replace, function()
    local buf = vim.api.nvim_get_current_buf()
    -- Exclusive Visual mode normally draws the primary cursor as a thin bar.
    local guicursor = vim.o.guicursor
    vim.opt.guicursor:append("ve:block-MCursor")
    vim.b.replace_occurrences = true
    vim.cmd.redrawstatus()
    vim.api.nvim_create_autocmd("ModeChanged", {
        pattern = "v:*",
        once = true,
        callback = function()
            vim.o.guicursor = guicursor
            vim.on_key(nil, input)
            vim.b[buf].replace_occurrences = nil
        end,
    })

    vim.on_key(function(key, typed)
        if key ~= typed or vim.api.nvim_get_current_buf() ~= buf or vim.fn.mode() ~= "v" then
            return
        end
        if key == vim.keycode("<Del>") or key == vim.keycode("<BS>") then
            key = ""
        elseif key ~= "\r" and (vim.fn.strchars(key) ~= 1 or key:byte() < 32) then
            return
        end
        vim.api.nvim_feedkeys("c" .. key, "ni", false)
        return ""
    end, input)
end, { desc = "Type to replace selected occurrences" })

local function warn_selection()
    vim.notify("Ctrl+D requires a whole word selected in Visual or Select mode", vim.log.levels.WARN)
end

map({ "n", "i" }, "<C-d>", warn_selection, { desc = "Warn when Ctrl+D has no selection" })

-- Leaving Visual mode moves secondary cursors to the ends of the matches.
-- Restore their starts after advancing the primary cursor, before running gn.
map("n", "<Plug>(pin-occurrences)", function()
    for _, pos in ipairs(vim.b.occurrence_starts) do
        vim.api.nvim_buf_set_extmark(0, cursors, pos[2], pos[3], {})
    end
    vim.b.occurrence_starts = nil
end)

local function select_next()
    local mode = vim.fn.mode()
    if mode ~= "v" and mode ~= "s" then
        return warn_selection()
    end

    local anchor, cursor = vim.fn.getpos("v"), vim.fn.getpos(".")
    local opts = { exclusive = vim.o.selection == "exclusive" }
    local lines = vim.fn.getregion(anchor, cursor, opts)
    local text = table.concat(lines, "\n")
    if text == "" then
        return warn_selection()
    end

    -- Use 'iskeyword' for both the initial selection and subsequent matches.
    -- Otherwise gn can silently move a partial selection to a different word.
    local start = vim.fn.getregionpos(anchor, cursor, opts)[1][1]
    local col = start[3] - 1
    local left = vim.fn.match(text, [[^\k]]) == 0 and [[\<]] or ""
    local right = vim.fn.match(text, [[\k$]]) >= 0 and [[\>]] or ""
    local literal = vim.fn.escape(text, "\\"):gsub("\n", "\\n")
    local pattern = [[\V\C]] .. left .. literal .. right
    local context = vim.fn.getline(start[2], start[2] + #lines - 1)
    local at_start = [[\%]] .. start[3] .. "c" .. pattern
    if vim.fn.match(table.concat(context, "\n"), at_start) ~= col then
        return warn_selection()
    end

    vim.fn.setreg("/", pattern)
    local positions = vim.api.nvim_buf_get_extmarks(0, cursors, 0, -1, {})
    table.insert(positions, { 0, start[2] - 1, col })
    vim.b.occurrence_starts = positions
    vim.api.nvim_buf_clear_namespace(0, cursors, 0, -1)
    local keys = (mode == "s" and "<C-g>" or "") .. "<Esc>`<n<Plug>(pin-occurrences)gn" .. replace
    vim.api.nvim_feedkeys(vim.keycode(keys), "nit", false)
end

map({ "x", "s" }, "<C-d>", select_next, { desc = "Add the next whole-word match" })

local function status()
    -- Ctrl+D already shows the current search match and total.
    if vim.b.replace_occurrences then
        return ""
    end
    local count = #vim.api.nvim_buf_get_extmarks(0, cursors, 0, -1, {})
    if count == 0 then
        return ""
    end
    -- Alt+click pins the primary, while vertical placement leaves it unmarked.
    if not primary_pinned() then
        count = count + 1
    end
    return ("[%d]"):format(count)
end

vim.opt.statusline:append("%{v:lua.require'multicursor'.status()}")
return { status = status }
