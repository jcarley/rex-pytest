local commands = {
  RexPytestNearest = { "run_nearest", "Run the test under the cursor in a Rex pane" },
  RexPytestFile = { "run_file", "Run the current test file in a Rex pane" },
  RexPytestAll = { "run_all", "Run all tests in a Rex pane" },
  RexPytestLast = { "run_last", "Re-run the last pytest command in a Rex pane" },
  RexPytestPane = { "select_pane", "Choose the Rex pane that receives pytest commands" },
}

for name, c in pairs(commands) do
  vim.api.nvim_create_user_command(name, function()
    require("rex-pytest")[c[1]]()
  end, { desc = c[2] })
end
