-- Let long inline code, paths, and placeholders in PDFs break after a slash,
-- an underscore, a pipe, a comma, or a hyphen between two letters or digits, or before
-- a PHP arrow, and never inside an option such as --role.
-- Headings are left alone because their text is reused in PDF bookmarks.
-- Metadata is left alone because the title page and PDF properties reuse it.

local function skip_heading(el)
  return el, false
end

local function breakable_code(el)
  local doc = pandoc.Pandoc({ pandoc.Plain({ el }) })
  local tex = pandoc.write(doc, 'latex'):gsub('%s+$', '')
  -- Pandoc writes -- as -\/-, which is not a slash to break after.
  tex = tex:gsub('\\/', '{}')
  tex = tex:gsub('/', '/\\allowbreak{}')
  tex = tex:gsub('\\_', '\\_\\allowbreak{}')
  tex = tex:gsub(',(%w)', ',\\allowbreak{}%1')
  tex = tex:gsub('%-\\textgreater{}', '\\allowbreak{}%0')
  tex = tex:gsub('(%w)%-(%w)', '%1-\\allowbreak{}%2')
  tex = tex:gsub('\\textbar{}', '|'):gsub('|', '|\\allowbreak{}')
  return pandoc.RawInline('latex', tex)
end

-- Long plain text such as [CUSTOMIZE: /etc/letsencrypt/live/...].
local function breakable_text(el)
  if #el.text < 12 or not el.text:find('/', 1, true) then
    return nil
  end
  local out = pandoc.List()
  for part, slash in el.text:gmatch('([^/]*)(/?)') do
    if part .. slash ~= '' then
      out:insert(pandoc.Str(part .. slash))
      if slash ~= '' then
        out:insert(pandoc.RawInline('latex', '\\allowbreak{}'))
      end
    end
  end
  return out, false
end

function Pandoc(doc)
  doc.blocks = doc.blocks:walk({
    traverse = 'topdown',
    Header = skip_heading,
    Code = breakable_code,
    Str = breakable_text,
  })
  return doc
end
