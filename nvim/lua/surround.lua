local api, fn = vim.api, vim.fn
local M = {}

-- Operator end marks are inclusive and may point inside a multibyte character.
local function after_char(line, col)
    if col == 0 or col > #line then
        return #line
    end
    local offset = fn.byteidx(line, fn.charidx(line, col - 1) + 1)
    return offset < 0 and #line or offset
end

local function insert(row, offset, text)
    api.nvim_buf_set_text(0, row - 1, offset, row - 1, offset, { text })
end

local function surround_block(first, last, anchor, opening, closing)
    -- A manually forced block motion can leave marks from an older selection.
    local top, bottom = fn.getpos("'<"), fn.getpos("'>")
    local visual = fn.visualmode() == "\22"
        and top[2] == first[2] and bottom[2] == last[2]
        and fn.virtcol("'[", true)[1] == math.min(fn.virtcol("'<", true)[1], fn.virtcol("'>", true)[1])
    if visual and anchor then
        -- With $, a short destination can pull '[ left of the original anchor.
        -- Read the Visual mark anew for each replay, including backwards blocks.
        local left = fn.virtcol(anchor, true)[1]
        for row = first[2], last[2] do
            if left < fn.virtcol({ row, "$" }) then
                local start = fn.virtcol2col(0, row, left) - 1
                insert(row, #fn.getline(row), closing)
                insert(row, start, opening)
            end
        end
        return
    end

    -- Operator marks can lose the opposite corner when the last row is short.
    local regions = fn.getregionpos(visual and top or first, visual and bottom or last, {
        type = "\22",
        exclusive = visual and vim.o.selection == "exclusive",
        eol = true,
    })
    for _, region in ipairs(regions) do
        local start, finish = region[1], region[2]
        local row, col = start[2], start[3]
        local line = fn.getline(row)
        -- Include whole intersecting tabs, but never pad or wrap virtual space.
        if col > 0 and col <= #line then
            insert(row, after_char(line, finish[3]), closing)
            insert(row, col - 1, opening)
        end
    end
end

local function operator(opening, closing, anchor)
    return function(kind)
        if not vim.bo.modifiable then
            return
        end
        local first, last = fn.getpos("'["), fn.getpos("']")
        if kind == "block" then
            return surround_block(first, last, anchor, opening, closing)
        end
        -- An empty manual g@ motion can put '] on the preceding row.
        if last[2] < first[2] then
            return
        end

        local top, bottom = fn.getline(first[2]), fn.getline(last[2])
        local start, finish
        if kind == "line" then
            start = (top:find("%S") or 1) - 1
            finish = #bottom
        else
            start = first[3] - 1
            finish = after_char(bottom, last[3])
            if first[2] == last[2] and finish < start then
                return
            end
        end
        insert(last[2], finish, closing)
        insert(first[2], start, opening)
    end
end

local function mapping(opening, closing, select_mode)
    return function()
        if not vim.bo.modifiable then
            return ""
        end
        if select_mode and vim.snippet.active() then
            return opening
        end

        local mode = fn.mode()
        local anchor
        if (mode == "\22" or mode == "\19") and fn.winsaveview().curswant == vim.v.maxcol then
            anchor = fn.line("v") > fn.line(".") and "'>" or "'<"
        end
        -- Dot and secondary cursors invoke the current global operatorfunc.
        vim.o.operatorfunc = operator(opening, closing, anchor)
        return select_mode and "<C-g>g@" or "g@"
    end
end

function M.setup()
    for opening, closing in pairs({ ['"'] = '"', ["'"] = "'", ["("] = ")", ["["] = "]", ["{"] = "}" }) do
        local opts = { expr = true, desc = "Surround selection with " .. opening .. closing }
        vim.keymap.set("x", "<leader>s" .. opening, mapping(opening, closing, false), opts)
        vim.keymap.set("s", opening, mapping(opening, closing, true), opts)
    end
end

return M
