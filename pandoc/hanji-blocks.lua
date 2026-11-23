-- hanji-blocks.lua — map fenced divs and spans to hanji-blocks environments.
--   ::: {.prompt label="STYLE.md · 87 tokens"}   ->  \begin{prompt}[...]
--   ::: finding / caveat / method   (title="...")
--   ::: userturn / assistantturn
--   ::: toolcall / ::: toolresult (badge="...")  -- kept verbatim: put the
--       command in a fenced code block inside the div to keep its lines
--   ::: comparison  containing  ::: before / ::: after  (label="...")
--   [text]{.removed}  [text]{.added}
-- Other output formats are left untouched.

local ENVS = {
  prompt = true, finding = true, caveat = true, method = true,
  userturn = true, assistantturn = true,
  comparison = true, before = true, after = true,
}
local VERBATIM = { toolcall = true, toolresult = true }
local OPTION_KEYS = { "label", "title" }

local function is_latex()
  return FORMAT:match("latex") or FORMAT:match("beamer")
end

-- Escape LaTeX specials in an attribute value used as an optional argument.
local function escape(s)
  return (s:gsub("[\\{}$&#^_%%~]", {
    ["\\"] = "\\textbackslash{}", ["{"] = "\\{", ["}"] = "\\}",
    ["$"] = "\\$", ["&"] = "\\&", ["#"] = "\\#", ["^"] = "\\^{}",
    ["_"] = "\\_", ["%"] = "\\%", ["~"] = "\\textasciitilde{}",
  }))
end

-- Plain text of a tool turn: code blocks keep their lines; other blocks are
-- written as plain text with their line breaks preserved.
local function turn_text(div)
  local parts = {}
  for _, b in ipairs(div.content) do
    if b.t == "CodeBlock" then
      table.insert(parts, b.text)
    else
      local txt = pandoc.write(pandoc.Pandoc({ b }), "plain", { wrap_text = "preserve" })
      table.insert(parts, (txt:gsub("\n+$", "")))
    end
  end
  return table.concat(parts, "\n")
end

function Div(el)
  if not is_latex() then return nil end
  for _, cls in ipairs(el.classes) do
    if VERBATIM[cls] then
      local opt = ""
      if cls == "toolresult" and el.attributes.badge then
        opt = "[badge={" .. el.attributes.badge .. "}]"
      end
      return pandoc.RawBlock("latex",
        "\\begin{" .. cls .. "}" .. opt .. "\n" .. turn_text(el) .. "\n\\end{" .. cls .. "}")
    end
  end
  for _, cls in ipairs(el.classes) do
    if ENVS[cls] then
      local opt = ""
      for _, key in ipairs(OPTION_KEYS) do
        local v = el.attributes[key]
        if v then opt = "[" .. escape(v) .. "]"; break end
      end
      local out = { pandoc.RawBlock("latex", "\\begin{" .. cls .. "}" .. opt) }
      for _, b in ipairs(el.content) do table.insert(out, b) end
      table.insert(out, pandoc.RawBlock("latex", "\\end{" .. cls .. "}"))
      return out
    end
  end
end

function Span(el)
  if not is_latex() then return nil end
  for _, cls in ipairs(el.classes) do
    if cls == "removed" or cls == "added" then
      local out = { pandoc.RawInline("latex", "\\" .. cls .. "{") }
      for _, i in ipairs(el.content) do table.insert(out, i) end
      table.insert(out, pandoc.RawInline("latex", "}"))
      return out
    end
  end
end

-- Beamer: a slide holding a verbatim tool turn must be a fragile frame.
-- (Div runs before Pandoc, so by now tool turns are raw LaTeX blocks.)
local function holds_turn(block)
  local found = false
  pandoc.walk_block(pandoc.Div({ block }), {
    RawBlock = function(r)
      local t = r.text
      if t:find("\\begin{toolcall}", 1, true) == 1
        or t:find("\\begin{toolresult}", 1, true) == 1 then found = true end
    end,
  })
  return found
end

function Pandoc(doc)
  if not FORMAT:match("beamer") then return nil end
  local slide_level = PANDOC_WRITER_OPTIONS.slide_level or 2
  local current = nil
  for _, b in ipairs(doc.blocks) do
    if b.t == "Header" and b.level <= slide_level then
      current = (b.level == slide_level) and b or nil
    elseif current and holds_turn(b) and not current.classes:includes("fragile") then
      current.classes:insert("fragile")
    end
  end
  return doc
end
