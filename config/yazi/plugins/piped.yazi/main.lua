-- Preview: the output of a command. The command and its options follow the
-- plugin's name in yazi.toml; %w becomes the width of the pane, and the file
-- is appended. If the command fails, the plain file is shown.
local M = {}

function M:peek(job)
    -- yazi hands over a `--some-name=value` word under the name `some_name`,
    -- and the other words by position.
    local width, args = tostring(job.area.w), {}
    for key, value in pairs(job.args) do
        if type(key) == "string" then
            args[#args + 1] = ("--%s=%s"):format(key:gsub("_", "-"), (tostring(value):gsub("%%w", width)))
        end
    end
    for i = 2, #job.args do
        args[#args + 1] = (job.args[i]:gsub("%%w", width))
    end
    args[#args + 1] = tostring(job.file.url)

    local child = Command(job.args[1]):arg(args):stdout(Command.PIPED):stderr(Command.PIPED):spawn()
    if not child then
        return require("code"):peek(job)
    end

    local limit = job.area.h
    local i, lines, errs = 0, "", 0
    repeat
        local next, event = child:read_line()
        if event == 1 then
            errs = errs + 1
        elseif event ~= 0 then
            break
        else
            i = i + 1
            if i > job.skip then
                lines = lines .. next
            end
        end
    until i >= job.skip + limit

    child:start_kill()

    if i == 0 and errs > 0 then
        return require("code"):peek(job)
    end

    if job.skip > 0 and i < job.skip + limit then
        ya.emit("peek", { math.max(0, i - limit), only_if = job.file.url, upper_bound = true })
    else
        ya.preview_widget(job, ui.Text.parse(lines):area(job.area))
    end
end

function M:seek(job) require("code"):seek(job) end

return M
