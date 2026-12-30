# rex-pytest

Run pytest in another [Rex](https://www.superlogical.com/rex/docs/what-is-rex)
pane without leaving Neovim. It does for pytest and Rex what vim-rspec plus
tslime.vim did for rspec and Tmux.

## Requirements

- Neovim 0.11 or newer, running inside a Rex pane
- The Python tree-sitter parser (`:TSInstall python` with nvim-treesitter)
- The `rex` command on your `PATH`

## Install

With lazy.nvim:

```lua
{
  "jcarley/rex-pytest", -- or dir = "~/Projects/lua/rex-pytest"
  opts = {},
  keys = {
    { "<leader>tf", "<cmd>RexPytestFile<cr>", desc = "pytest: file" },
    { "<leader>ts", "<cmd>RexPytestNearest<cr>", desc = "pytest: nearest" },
    { "<leader>tl", "<cmd>RexPytestLast<cr>", desc = "pytest: last" },
    { "<leader>ta", "<cmd>RexPytestAll<cr>", desc = "pytest: all" },
  },
}
```

The plugin sets no keymaps of its own.

## Commands

| Command | Sends |
| --- | --- |
| `:RexPytestNearest` | The test under the cursor (see below) |
| `:RexPytestFile` | `pytest <current file>` |
| `:RexPytestAll` | `pytest`, or `pytest <test_dir>` if set |
| `:RexPytestLast` | The previous command again |
| `:RexPytestPane` | Choose the target pane again |

`:RexPytestNearest` picks the most specific target for the cursor position:

| Cursor is in | Command |
| --- | --- |
| A `test*` method of a `Test*` class | `pytest tests/test_mod.py::TestClass::test_method` |
| A module-level `test*` function | `pytest tests/test_mod.py::test_func` |
| A `Test*` class, outside a test method | `pytest tests/test_mod.py::TestClass` |
| Anywhere else in a Python file | `pytest tests/test_mod.py` |

A class that subclasses `TestCase` counts as a test class whatever its name.

From a buffer that isn't Python, `:RexPytestNearest` and `:RexPytestFile`
re-run the last command, so you can re-run a test while editing the code it
covers.

## Choosing the pane

The first command looks at the other terminal panes in Neovim's Rex tab. If
there is one, it is used. If there are several, you pick one from a list. The
choice lasts for the Neovim session; change it with `:RexPytestPane`. If the
pane is closed, the next command asks again.

## Configuration

Defaults:

```lua
require("rex-pytest").setup({
  command = "pytest", -- for example "uv run pytest"
  clear = true,       -- press ctrl+l in the pane before each run
  test_dir = nil,     -- folder for :RexPytestAll, for example "tests"
})
```

## Notes

- pytest runs the file on disk, so save before you run.
- Paths are relative to Neovim's working directory. Start the pane's shell in
  the same directory.

## Development

```sh
nvim -l tests/nearest_test.lua
```
