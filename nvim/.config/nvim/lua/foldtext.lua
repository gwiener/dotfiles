-- Fold text for treesitter folds.
--
-- A closed fold normally shows its first line. For a decorated definition that
-- line is a decorator, so a file where every function carries the same
-- decorator folds into a column of identical, useless titles. Render the
-- signature instead, and keep the decorator names as a short suffix.

local M = {}

local DEFINITIONS = {
  function_definition = true,
  class_definition = true,
  decorated_definition = true,
}

-- Longest parameter list shown verbatim; longer ones collapse to "(…)".
local MAX_PARAMS = 48

local function collapse(text)
  return (text:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end

local function node_text(buf, node)
  return node and collapse(vim.treesitter.get_node_text(node, buf)) or nil
end

-- The definition node this fold covers, or nil for any other kind of fold.
--
-- The node must span the whole fold, not merely start on its first line: a
-- multi-line decorator's argument list is itself foldable and starts on the
-- same line as the definition, and labelling that with the function signature
-- would be a lie.
local function definition_at(buf, foldstart, foldend)
  local ok, node = pcall(vim.treesitter.get_node, {
    bufnr = buf,
    pos = { foldstart - 1, vim.fn.indent(foldstart) },
  })
  if not ok then
    return nil
  end
  while node do
    local start_row, _, end_row = node:range()
    if start_row ~= foldstart - 1 then
      return nil
    end
    if DEFINITIONS[node:type()] and end_row == foldend - 1 then
      return node
    end
    node = node:parent()
  end
  return nil
end

-- Decorator names without their arguments: `@Planning.tool(...)` -> `@Planning.tool`
local function decorator_names(buf, node)
  local names = {}
  for child in node:iter_children() do
    if child:type() == "decorator" then
      local text = node_text(buf, child)
      names[#names + 1] = text:match("^@[%w_.]+") or text
    end
  end
  return names
end

local function signature_chunks(buf, node)
  local decorators = {}
  local def = node
  if node:type() == "decorated_definition" then
    decorators = decorator_names(buf, node)
    def = node:field("definition")[1]
  end
  if not def then
    return nil
  end

  local chunks = {}
  local function add(text, hl)
    if text and text ~= "" then
      chunks[#chunks + 1] = { text, hl }
    end
  end

  local is_class = def:type() == "class_definition"
  if vim.treesitter.get_node_text(def, buf):match("^async%s") then
    add("async ", "@keyword")
  end
  add(is_class and "class " or "def ", "@keyword.function")
  add(node_text(buf, def:field("name")[1]), is_class and "@type" or "@function")

  local params = node_text(buf, def:field(is_class and "superclasses" or "parameters")[1])
  if params then
    add(#params > MAX_PARAMS and "(…)" or params, "@punctuation.bracket")
  end

  local returns = node_text(buf, def:field("return_type")[1])
  if returns then
    add(" -> ", "@punctuation.delimiter")
    add(returns, "@type")
  end
  add(":", "@punctuation.delimiter")

  if #decorators > 0 then
    add("  " .. table.concat(decorators, " "), "@attribute")
  end
  return chunks
end

-- Split out from M.foldtext() so it can be exercised without a real fold.
function M.render(buf, foldstart, foldend)
  local line = vim.api.nvim_buf_get_lines(buf, foldstart - 1, foldstart, false)[1] or ""
  local chunks = { { line:match("^%s*") or "", "Folded" } }

  local node = definition_at(buf, foldstart, foldend)
  local signature = node and signature_chunks(buf, node)
  if signature then
    vim.list_extend(chunks, signature)
  else
    chunks[#chunks + 1] = { collapse(line), "Folded" }
  end

  chunks[#chunks + 1] = { ("  ⋯ %d lines"):format(foldend - foldstart + 1), "Comment" }
  return chunks
end

function M.foldtext()
  return M.render(vim.api.nvim_get_current_buf(), vim.v.foldstart, vim.v.foldend)
end

return M
