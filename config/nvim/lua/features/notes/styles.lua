-- Markdown highlight groups from the rich theme that yazi's preview also
-- reads, so a note looks the same in both. Styles name ANSI colours, which
-- are terminal palette slots 0-15.
local M = {}

M.file = vim.fs.normalize("~/.config/theme/markdown.ini")

local slots = {}
for index, name in ipairs({ "black", "red", "green", "yellow", "blue", "magenta", "cyan", "white" }) do
    slots[name] = index - 1
    slots["bright_" .. name] = index + 7
end

-- rich style -> the groups it drives
local targets = {
    ["markdown.strong"] = { "@markup.strong" },
    ["markdown.em"] = { "@markup.italic" },
    ["markdown.s"] = { "@markup.strikethrough" },
    ["markdown.code"] = { "RenderMarkdownCodeInline", "@markup.raw.markdown_inline" },
    ["markdown.link"] = { "@markup.link.label.markdown_inline", "@markup.link.markdown_inline" },
    ["markdown.link_url"] = { "@markup.link.url.markdown_inline" },
    ["markdown.math"] = { "@markup.math" },
    ["markdown.item.bullet"] = { "RenderMarkdownBullet", "@markup.list.markdown" },
    ["markdown.checkbox"] = { "RenderMarkdownUnchecked" },
    ["markdown.checkbox.checked"] = { "RenderMarkdownChecked" },
    ["markdown.block_quote"] = { "RenderMarkdownQuote", "@markup.quote.markdown" },
    ["markdown.hr"] = { "RenderMarkdownDash" },
    ["markdown.table.border"] = { "RenderMarkdownTableHead", "RenderMarkdownTableRow" },
    ["markdown.table.header"] = { "@markup.heading.markdown" },
    ["markdown.callout.info"] = { "RenderMarkdownInfo" },
    ["markdown.callout.success"] = { "RenderMarkdownSuccess" },
    ["markdown.callout.hint"] = { "RenderMarkdownHint" },
    ["markdown.callout.warn"] = { "RenderMarkdownWarn" },
    ["markdown.callout.error"] = { "RenderMarkdownError" },
}
for level = 1, 6 do
    targets["markdown.h" .. level] = {
        "RenderMarkdownH" .. level,
        "RenderMarkdownH" .. level .. "Bg",
        "@markup.heading." .. level .. ".markdown",
    }
end

local attributes = {
    bold = "bold",
    b = "bold",
    dim = "dim",
    d = "dim",
    italic = "italic",
    i = "italic",
    underline = "underline",
    u = "underline",
    strike = "strikethrough",
    s = "strikethrough",
    reverse = "reverse",
    r = "reverse",
}

local function slot(word) return slots[word] or tonumber(word:match("^color%((%d+)%)$")) end

-- "bold dim yellow on black" -> highlight definition. Text without a colour
-- keeps the terminal's foreground, as it does in the preview.
local function parse(style)
    local hl, words = { ctermfg = slots.white }, vim.split(vim.trim(style):lower(), "%s+")
    local i = 1
    while i <= #words do
        local word = words[i]
        if word == "not" then
            i = i + 1
        elseif word == "on" then
            i = i + 1
            hl.ctermbg = slot(words[i] or "")
        elseif attributes[word] then
            hl[attributes[word]] = true
        else
            hl.ctermfg = slot(word) or hl.ctermfg
        end
        i = i + 1
    end
    return hl
end

local function read()
    local styles, section = {}, nil
    local ok, lines = pcall(vim.fn.readfile, M.file)
    for _, line in ipairs(ok and lines or {}) do
        line = vim.trim(line)
        local name = line:match("^%[(.-)%]$")
        if name then
            section = name
        elseif section == "styles" and not line:match("^[#;]") then
            local key, value = line:match("^([%w._-]+)%s*[=:]%s*(.-)$")
            if key then
                styles[key] = value
            end
        end
    end
    return styles
end

function M.apply()
    -- code blocks sit on the plain page
    vim.api.nvim_set_hl(0, "RenderMarkdownCode", {})
    for key, style in pairs(read()) do
        for _, group in ipairs(targets[key] or {}) do
            vim.api.nvim_set_hl(0, group, parse(style))
        end
    end
end

function M.setup()
    local group = vim.api.nvim_create_augroup("notes_styles", { clear = true })
    vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = M.apply })
    vim.api.nvim_create_autocmd("BufWritePost", { group = group, pattern = "*/markdown.ini", callback = M.apply })
    M.apply()
end

return M
