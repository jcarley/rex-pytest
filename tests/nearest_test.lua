-- Run from the repo root: nvim -l tests/nearest_test.lua
vim.opt.rtp:prepend(".")
local rp = require("rex-pytest")

local src = [[
import pytest

def helper():
    pass

def test_func():
    assert True

class TestClass:
    x = 1

    def test_method(self):
        def inner():
            pass
        assert True

    def not_a_test(self):
        pass

    @pytest.mark.parametrize("a", [1])
    def test_param(self, a):
        pass

class Helper:
    def test_ignored(self):
        pass

class UserTests(unittest.TestCase):
    def test_login(self):
        pass
]]

local buf = vim.api.nvim_create_buf(false, true)
vim.api.nvim_buf_set_name(buf, vim.fn.getcwd() .. "/tests/test_mod.py")
vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(src, "\n"))

local f = "tests/test_mod.py"
-- { 1-indexed line, 0-indexed col, expected }
local cases = {
  { 1, 0, f }, -- import
  { 4, 4, f }, -- inside a non-test function
  { 7, 4, f .. "::test_func" },
  { 10, 4, f .. "::TestClass" }, -- class body
  { 12, 0, f .. "::TestClass::test_method" }, -- def line, cursor in the indentation
  { 14, 12, f .. "::TestClass::test_method" }, -- nested function
  { 18, 8, f .. "::TestClass" }, -- non-test method
  { 20, 6, f .. "::TestClass::test_param" }, -- decorator line
  { 25, 8, f }, -- class pytest does not collect
  { 29, 8, f .. "::UserTests::test_login" }, -- unittest.TestCase subclass
}

for _, c in ipairs(cases) do
  local got = assert(rp.node_id(buf, c[1] - 1, c[2]))
  assert(got == c[3], ("line %d: expected %s, got %s"):format(c[1], c[3], got))
end
print("ok: " .. #cases .. " cases\n")
