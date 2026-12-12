-- From the repository root, run nvim --clean --headless -n -l nvim/tests/surround.lua
vim.opt.runtimepath:prepend(vim.fn.getcwd() .. "/nvim")
require("options")
require("keymaps")
vim.opt.clipboard = ""

local api = vim.api
local function keys(input)
    api.nvim_feedkeys(vim.keycode(input), "xt", false)
    assert(vim.v.errmsg == "", vim.v.errmsg)
end

local function expect(expected)
    local actual = api.nvim_buf_get_lines(0, 0, -1, false)
    assert(vim.deep_equal(actual, expected), vim.inspect(actual) .. " expected " .. vim.inspect(expected))
end

local function check(lines, selection, expected)
    vim.cmd("enew!")
    api.nvim_buf_set_lines(0, 0, -1, false, lines)
    keys("gg0" .. selection .. " s(")
    expect(expected)
end

check({ "" }, "v", { "()" })
check({ "" }, "V", { "()" })
check({ "abc" }, "3lv", { "abc()" })
check({ "hello!" }, "5lv5h", { "(hello)!" })
check({ "café!" }, "v4l", { "(café)!" })
check({ "é!" }, "vl", { "(é)!" })
check({ "abc", "def" }, "lvj1l", { "a(bc", "de)f" })
check({ "  code", "" }, "Vj", { "  (code", ")" })
check({ "   " }, "V", { "(   )" })

local block = { "hello world", "hi", "", "hello world" }
local wrapped = { "hello (world)", "hi", "", "hello (world)" }
check(block, "6l<C-q>3j5l", wrapped)
keys("u")
expect(block)
keys("<C-r>")
expect(wrapped)
check({ "hello world", "\tabc", "hello world" }, "6l<C-q>2j2l", { "hello (wo)rld", "(\t)abc", "hello (wo)rld" })
check({ "hello world", "hello worldddd", "hello wo" }, "6l<C-q>2j$", {
    "hello (world)", "hello (worldddd)", "hello (wo)",
})
check({ "hi", "hello world", "hello wo" }, "2j6l<C-q>2k$", { "hi", "hello (world)", "hello (wo)" })
check({ "hello world", "hi", "abcdef", "" }, "6l<C-q>j$", { "hello (world)", "hi", "abcdef", "" })
keys("3G02l.")
expect({ "hello (world)", "hi", "ab(cdef)", "" })

check({ "alpha foo", "beta bar" }, "viw", { "(alpha) foo", "beta bar" })
keys("j0.")
expect({ "(alpha) foo", "(beta) bar" })
keys("0g@0")
expect({ "(alpha) foo", "(beta) bar" })
keys("gg0<S-Right>[")
expect({ "[(]alpha) foo", "(beta) bar" })
vim.bo.modifiable = false
keys("gg0viw s(<Esc>")
expect({ "[(]alpha) foo", "(beta) bar" })
print("Surround checks passed")
