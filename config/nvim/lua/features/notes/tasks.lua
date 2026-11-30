-- The task board: every task is a card in one file, in the format of the
-- Obsidian Kanban plugin:
--   ## Lane
--   **Complete**                   marks the lane whose cards are ticked
--   - [ ] **Lead** — detail → [[note]] @{2026-10-29} ^card-id
-- Notes link a card as [[tasks#^card-id|task]].
local M = {}

---@type string? path of the board, set by features/notes.lua where there is a vault
M.file = nil

local COMPLETE = "**Complete**"
local card_pattern = "^%s*[-*+] %[(.)%] "
local date_pattern = "@{(%d%d%d%d%-%d%d%-%d%d)}"

local DAY = 86400

local function iso(t) return os.date("%Y-%m-%d", t) end

local function to_time(date)
    local y, m, d = date:match("^(%d%d%d%d)-(%d%d)-(%d%d)$")
    if not y then
        return nil
    end
    local t = os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 })
    -- os.time rolls 2026-13-01 over into 2027; reject it instead
    return iso(t) == date and t or nil
end

local function add_days(date, n) return iso(to_time(date) + n * DAY) end

local function today() return iso(os.time()) end

---Lanes of a board, in order: name, heading line, the line cards are appended
---after, whether it is the Done lane, and its cards (line numbers, 1-based).
function M.lanes(lines)
    local lanes, lane = {}, nil
    for i, line in ipairs(lines) do
        if line == "***" or line:match("^%%%% kanban:settings") then
            break
        end
        local name = line:match("^## (.+)$")
        if name then
            lane = { name = name, head = i, last = i, complete = false, cards = {} }
            table.insert(lanes, lane)
        elseif lane and line == COMPLETE then
            lane.complete, lane.last = true, i
        elseif lane and line:match(card_pattern) then
            table.insert(lane.cards, i)
            lane.last = i
        elseif lane and line:match("^%s+%S") and lane.last == i - 1 and #lane.cards > 0 then
            lane.last = i -- a card's continuation line
        end
    end
    return lanes
end

local function lane_of(lanes, lnum)
    for _, lane in ipairs(lanes) do
        if lnum > lane.head and lnum <= lane.last then
            return lane
        end
    end
end

---First and last line of the card at `lnum`, with its indented continuation.
local function card_range(lines, lnum)
    local last = lnum
    while lines[last + 1] and lines[last + 1]:match("^%s+%S") and not lines[last + 1]:match(card_pattern) do
        last = last + 1
    end
    return lnum, last
end

local function board_buf()
    local buf = vim.fn.bufadd(M.file)
    vim.fn.bufload(buf)
    return buf
end

local function save(buf)
    vim.api.nvim_buf_call(buf, function() vim.cmd("silent update") end)
end

local function set_status(line, status) return (line:gsub("^(%s*[-*+] )%[.%]", "%1[" .. status .. "]", 1)) end

---Move the card at `lnum` to the end of lane `name`, ticking it when the lane
---is Done and unticking it when it leaves Done.
local function move(buf, lnum, name, status)
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local first, last = card_range(lines, lnum)
    local card = vim.list_slice(lines, first, last)
    local from = lane_of(M.lanes(lines), lnum)
    vim.api.nvim_buf_set_lines(buf, first - 1, last, false, {})

    lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local to
    for _, lane in ipairs(M.lanes(lines)) do
        if lane.name == name then
            to = lane
        end
    end
    if status then
        card[1] = set_status(card[1], status)
    elseif to.complete and card[1]:match(card_pattern) == " " then
        card[1] = set_status(card[1], "x")
    elseif from and from.complete and not to.complete then
        card[1] = set_status(card[1], " ")
    end
    if to.last == to.head then
        table.insert(card, 1, "") -- an empty lane: keep the blank line under its heading
    end
    vim.api.nvim_buf_set_lines(buf, to.last, to.last, false, card)
    save(buf)
end

local function pick_lane(prompt, exclude, on_lane)
    local names = {}
    for _, lane in ipairs(M.lanes(vim.api.nvim_buf_get_lines(board_buf(), 0, -1, false))) do
        if lane.name ~= exclude then
            table.insert(names, lane.name)
        end
    end
    vim.ui.select(names, { prompt = prompt }, function(name)
        if name then
            on_lane(name)
        end
    end)
end

---The card under the cursor, if the cursor is on the board.
local function cursor_card()
    if vim.api.nvim_buf_get_name(0) ~= M.file then
        return nil
    end
    local lnum = vim.api.nvim_win_get_cursor(0)[1]
    local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    while lnum > 1 and not lines[lnum]:match(card_pattern) and lines[lnum]:match("^%s+%S") do
        lnum = lnum - 1 -- on a continuation line: use its card
    end
    local status = lines[lnum]:match(card_pattern)
    if not status then
        return nil
    end
    return lnum, status, lane_of(M.lanes(lines), lnum)
end

function M.open() vim.cmd.edit(vim.fn.fnameescape(M.file)) end

function M.move_card()
    local lnum, _, lane = cursor_card()
    if not lnum then
        return vim.notify("Not on a card in tasks.md", vim.log.levels.WARN)
    end
    pick_lane("Move to", lane and lane.name, function(name) move(0, lnum, name) end)
end

---Tick a card (it moves to Done), or untick one in Done (pick its lane).
function M.toggle_done()
    local lnum, status, lane = cursor_card()
    if not lnum then
        -- elsewhere the key keeps obsidian.nvim's checkbox toggle
        return vim.cmd("Obsidian toggle_checkbox")
    end
    if status == " " then
        for _, l in ipairs(M.lanes(vim.api.nvim_buf_get_lines(0, 0, -1, false))) do
            if l.complete then
                return move(0, lnum, l.name, "x")
            end
        end
    end
    pick_lane("Back to", lane and lane.name, function(name) move(0, lnum, name, " ") end)
end

---Drop a card: it moves to Done unticked-but-closed ([-]), so links to it
---still resolve until the weekly review archives it.
function M.drop()
    local lnum = cursor_card()
    if not lnum then
        return vim.notify("Not on a card in tasks.md", vim.log.levels.WARN)
    end
    for _, l in ipairs(M.lanes(vim.api.nvim_buf_get_lines(0, 0, -1, false))) do
        if l.complete then
            return move(0, lnum, l.name, "-")
        end
    end
end

local weekdays = { sun = 1, mon = 2, tue = 3, wed = 4, thu = 5, fri = 6, sat = 7 }

---Read "today", "tom", "fri", "+3d", "+2w", "11-13" or "2026-11-13".
---Returns the ISO date, false to clear, or nil if it can't be read.
function M.parse_date(input)
    local s = vim.trim(input:lower())
    local t = today()
    if s == "" then
        return false
    elseif s == "today" or s == "tod" then
        return t
    elseif s == "tomorrow" or s == "tom" then
        return add_days(t, 1)
    elseif s:match("^%d%d%d%d%-%d%d%-%d%d$") then
        return to_time(s) and s or nil
    end
    local n, unit = s:match("^%+(%d+)([dw]?)$")
    if n then
        return add_days(t, tonumber(n) * (unit == "w" and 7 or 1))
    end
    local wanted = weekdays[s:sub(1, 3)]
    if wanted and s:match("^%a+$") then
        local ahead = (wanted - os.date("*t", to_time(t)).wday) % 7
        return add_days(t, ahead == 0 and 7 or ahead)
    end
    local md = s:match("^(%d%d%-%d%d)$")
    if md then
        local date = t:sub(1, 5) .. md
        if to_time(date) and date < t then
            date = tostring(tonumber(t:sub(1, 4)) + 1) .. "-" .. md
        end
        return to_time(date) and date or nil
    end
end

---Set or clear the card's deadline, @{date}, kept before its block ID.
function M.set_deadline()
    local lnum = cursor_card()
    if not lnum then
        return vim.notify("Not on a card in tasks.md", vim.log.levels.WARN)
    end
    local line = vim.api.nvim_buf_get_lines(0, lnum - 1, lnum, false)[1]
    vim.ui.input(
        { prompt = "Deadline (fri, +2w, 11-13, 2026-11-13; empty clears): ", default = line:match(date_pattern) or "" },
        function(input)
            if input == nil then
                return
            end
            local date = M.parse_date(input)
            if date == nil then
                return vim.notify("Can't read the date: " .. input, vim.log.levels.WARN)
            end
            local body, id = line:gsub("%s*" .. date_pattern, ""):match("^(.-)(%s*%^[%w%-]+)$")
            body, id = body or line:gsub("%s*" .. date_pattern, ""), id or ""
            local new = body .. (date and " @{" .. date .. "}" or "") .. id
            vim.api.nvim_buf_set_lines(0, lnum - 1, lnum, false, { new })
            save(0)
        end
    )
end

local function slug(text, taken)
    local words = {}
    for word in text:gsub("%[%[.-%]%]", ""):lower():gmatch("[%w]+") do
        if #words < 3 then
            table.insert(words, word)
        end
    end
    local base = #words > 0 and table.concat(words, "-") or "task"
    local id, n = base, 1
    while taken[id] do
        n = n + 1
        id = base .. "-" .. n
    end
    return id
end

---Add a card to a lane. From any other note, also link it below the cursor,
---so a meeting's actions or a daily note point at the card.
function M.capture()
    local from_note = vim.bo.filetype == "markdown" and vim.api.nvim_buf_get_name(0) ~= M.file
    local here = vim.api.nvim_get_current_buf()
    local row = vim.api.nvim_win_get_cursor(0)[1]
    vim.ui.input({ prompt = "New task: " }, function(text)
        if not text or vim.trim(text) == "" then
            return
        end
        text = vim.trim(text)
        pick_lane("Lane", nil, function(name)
            local buf = board_buf()
            local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
            local card = "- [ ] " .. text
            local id
            if from_note then
                local taken = {}
                for _, line in ipairs(lines) do
                    local found = line:match("%^([%w%-]+)%s*$")
                    if found then
                        taken[found] = true
                    end
                end
                id = slug(text, taken)
                card = card .. " ^" .. id
            end
            for _, lane in ipairs(M.lanes(lines)) do
                if lane.name == name then
                    local insert = { card }
                    if lane.last == lane.head then
                        table.insert(insert, 1, "")
                    end
                    vim.api.nvim_buf_set_lines(buf, lane.last, lane.last, false, insert)
                end
            end
            save(buf)
            if id then
                local plain = text:gsub("%*%*", "")
                vim.api.nvim_buf_set_lines(
                    here,
                    row,
                    row,
                    false,
                    { "- " .. plain .. " · [[tasks#^" .. id .. "|task]]" }
                )
            end
            vim.notify("Added to " .. name)
        end)
    end)
end

local lane_hl = {
    ["Today"] = "DiagnosticWarn",
    ["This week"] = "DiagnosticInfo",
    ["Waiting"] = "Special",
    ["Backlog"] = "Comment",
    ["Done"] = "DiagnosticOk",
}

---Where each linked card is: block ID → lane name ("Archive" past the ***).
local function card_lanes()
    if not M.file then
        return {}
    end
    local lines
    local buf = vim.fn.bufnr(M.file)
    if buf ~= -1 and vim.api.nvim_buf_is_loaded(buf) then
        lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    elseif vim.uv.fs_stat(M.file) then
        lines = vim.fn.readfile(M.file)
    else
        return {}
    end
    local where, lane = {}, nil
    for _, line in ipairs(lines) do
        lane = line:match("^## (.+)$") or lane
        local id = line:match(card_pattern) and line:match("%^([%w%-]+)%s*$")
        if id then
            where[id] = lane
        end
    end
    return where
end

local function due_label(date, closed)
    local t = today()
    local label = os.date("%a %-d %b", to_time(date))
    if date == t then
        label = "today"
    elseif date == add_days(t, 1) then
        label = "tomorrow"
    end
    local hl = "DiagnosticHint"
    if closed then
        hl = "Comment"
    elseif date < t then
        hl, label = "DiagnosticError", label .. ", overdue"
    elseif date <= add_days(t, 2) then
        hl = "DiagnosticError"
    elseif date <= add_days(t, 7) then
        hl = "DiagnosticWarn"
    end
    return " due " .. label .. " ", hl
end

---render-markdown handler: deadlines as labels, block IDs and Kanban's own
---markup hidden, and links to cards shown as the lane the card is in.
function M.render(ctx)
    local marks = {}
    local start_row, _, end_row = ctx.root:range()
    local lines = vim.api.nvim_buf_get_lines(ctx.buf, start_row, end_row + 1, false)
    local is_board = vim.api.nvim_buf_get_name(ctx.buf) == M.file
    local where
    local settings_from
    for i, line in ipairs(lines) do
        local row = start_row + i - 1
        if is_board then
            if line:match("^%%%% kanban:settings") then
                settings_from = row
            elseif line == COMPLETE or line == "***" then
                marks[#marks + 1] = {
                    conceal = true,
                    start_row = row,
                    start_col = 0,
                    opts = { end_row = row, end_col = #line, conceal = "" },
                }
            end
            local status = line:match(card_pattern)
            if status then
                local s, e, date = line:find("%s*" .. date_pattern)
                if s then
                    local text, hl = due_label(date, status ~= " ")
                    marks[#marks + 1] =
                        { conceal = true, start_row = row, start_col = s - 1, opts = { end_col = e, conceal = "" } }
                    marks[#marks + 1] = {
                        conceal = true,
                        start_row = row,
                        start_col = s - 1,
                        opts = { virt_text = { { " " }, { text, hl } }, virt_text_pos = "inline" },
                    }
                end
                local is = line:find("%s*%^[%w%-]+%s*$")
                if is then
                    marks[#marks + 1] = {
                        conceal = true,
                        start_row = row,
                        start_col = is - 1,
                        opts = { end_col = #line, conceal = "" },
                    }
                end
            end
        end
        for s, id, e in line:gmatch("()%[%[tasks#%^([%w%-]+)|[^%]]*%]%]()") do
            where = where or card_lanes()
            local lane = where[id]
            local text = lane and lane:lower() or "missing card"
            local hl = lane and (lane_hl[lane] or "DiagnosticOk") or "DiagnosticError"
            marks[#marks + 1] =
                { conceal = true, start_row = row, start_col = s - 1, opts = { end_col = e - 1, conceal = "" } }
            marks[#marks + 1] = {
                conceal = true,
                start_row = row,
                start_col = s - 1,
                opts = { virt_text = { { text, hl } }, virt_text_pos = "inline" },
            }
        end
    end
    if settings_from then
        marks[#marks + 1] = {
            conceal = false,
            start_row = settings_from,
            start_col = 0,
            opts = { end_row = start_row + #lines - 1, conceal_lines = "" },
        }
    end
    return marks
end

return M
