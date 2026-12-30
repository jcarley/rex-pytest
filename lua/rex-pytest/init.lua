local M = {}

M.config = {
  command = "pytest",
  clear = true,
  test_dir = nil,
}

local pane, last

function M.setup(opts)
  M.config = vim.tbl_extend("force", M.config, opts or {})
end

local function err(msg)
  vim.notify("rex-pytest: " .. msg, vim.log.levels.ERROR)
end

local function rex(...)
  local ok, r = pcall(function(...)
    return vim.system({ "rex", ... }, { text = true }):wait()
  end, ...)
  if not ok then
    return false, "could not run the rex command"
  end
  return r.code == 0, r.code == 0 and r.stdout or vim.trim(r.stderr)
end

--- Ask which pane in the current Rex tab receives commands, then call cb(block_id).
function M.select_pane(cb)
  local me = vim.env.REX_BLOCK
  if not me or me == "" then
    return err("not running inside Rex ($REX_BLOCK is unset)")
  end
  local ok, out = rex("block", "ls", "--json")
  if not ok then
    return err(out)
  end
  local blocks = vim.json.decode(out).blocks or {}
  local window
  for _, b in ipairs(blocks) do
    if b.block_id == me then
      window = b.window_id
    end
  end
  if not window then
    return err("$REX_BLOCK is not a pane in the current Rex session")
  end
  local panes, n = {}, 0
  for _, b in ipairs(blocks) do
    if b.window_id == window then
      n = n + 1
      if b.block_id ~= me and (b.flavor or ""):find("terminal", 1, true) then
        b.position = n
        panes[#panes + 1] = b
      end
    end
  end

  local function chosen(b)
    if b then
      pane = b.block_id
      if cb then
        cb(pane)
      end
    end
  end
  if #panes == 0 then
    err("no other terminal pane in this Rex tab; split one first")
  elseif #panes == 1 then
    chosen(panes[1])
  else
    vim.ui.select(panes, {
      prompt = "Send pytest to Rex pane:",
      format_item = function(b)
        return ("pane %d  %s  %s"):format(b.position, b.label or "", b.block_id:sub(-6))
      end,
    }, chosen)
  end
end

local function send(cmd)
  last = cmd
  local function go(p)
    local steps = { { "send", "-b", p, cmd }, { "send-key", "-b", p, "enter" } }
    if M.config.clear then
      table.insert(steps, 1, { "send-key", "-b", p, "ctrl+l" })
    end
    for _, args in ipairs(steps) do
      local ok, out = rex(unpack(args))
      if not ok then
        pane = nil -- ask again next time; the pane has probably been closed
        return err(out)
      end
    end
  end
  if pane then
    go(pane)
  else
    M.select_pane(go)
  end
end

local function command(target)
  if not target or target == "" then
    return M.config.command
  end
  if target:find("[^%w_./:-]") then
    target = vim.fn.shellescape(target)
  end
  return M.config.command .. " " .. target
end

--- pytest node ID for a 0-indexed position in a Python buffer, or nil with an error message.
function M.node_id(buf, row, col)
  local file = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":.")
  local parser = vim.treesitter.get_parser(buf, "python", { error = false })
  if not parser then
    return nil, "the Python tree-sitter parser is not installed"
  end
  parser:parse()
  -- A cursor in the indentation of a `def` line is outside the def's node; move it onto the text.
  local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ""
  col = math.max(col, (line:find("%S") or 1) - 1)

  local names, prev = {}, nil
  local node = vim.treesitter.get_node({ bufnr = buf, pos = { row, col } })
  while node do
    local t = node:type()
    if t == "decorated_definition" and node:field("definition")[1] ~= prev then
      -- The cursor is on a decorator, which belongs to the definition below it.
      node, t = node:field("definition")[1], node:field("definition")[1]:type()
    end
    if t == "class_definition" or t == "function_definition" then
      local name = vim.treesitter.get_node_text(node:field("name")[1], buf)
      local bases = node:field("superclasses")[1]
      -- pytest collects test* functions, Test* classes and unittest.TestCase subclasses.
      local collected = name:find(t == "class_definition" and "^Test" or "^test")
        or (bases and vim.treesitter.get_node_text(bases, buf):find("TestCase", 1, true))
      table.insert(names, 1, { t == "class_definition", name, collected })
    end
    prev, node = node, node:parent()
  end

  local id = { file }
  for _, n in ipairs(names) do
    if n[3] then
      id[#id + 1] = n[2]
    end
    if not (n[1] and n[3]) then
      break
    end
  end
  return table.concat(id, "::")
end

function M.run_last()
  if not last then
    return err("no pytest command has been run yet")
  end
  send(last)
end

function M.run_nearest()
  if vim.bo.filetype ~= "python" then
    return M.run_last()
  end
  if vim.api.nvim_buf_get_name(0) == "" then
    return err("the buffer has no file name")
  end
  local pos = vim.api.nvim_win_get_cursor(0)
  local id, msg = M.node_id(0, pos[1] - 1, pos[2])
  if not id then
    return err(msg)
  end
  send(command(id))
end

function M.run_file()
  if vim.bo.filetype ~= "python" then
    return M.run_last()
  end
  if vim.api.nvim_buf_get_name(0) == "" then
    return err("the buffer has no file name")
  end
  send(command(vim.fn.expand("%:.")))
end

function M.run_all()
  send(command(M.config.test_dir and vim.fs.normalize(M.config.test_dir)))
end

return M
