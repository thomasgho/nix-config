-- Project root of a buffer: the root of an attached language server, else
-- the nearest directory holding .git or lua/, else the working directory.
local M = {}

local cache = {}

vim.api.nvim_create_autocmd({ "LspAttach", "BufWritePost", "DirChanged", "BufEnter" }, {
    group = vim.api.nvim_create_augroup("lib_root", { clear = true }),
    callback = function(ev) cache[ev.buf] = nil end,
})

local function detect(buf)
    local name = vim.api.nvim_buf_get_name(buf)
    local path = name ~= "" and vim.uv.fs_realpath(name) or nil
    if path then
        local best
        for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
            local root = client.name ~= "copilot" and client.root_dir
            if root and vim.startswith(path, root) and (not best or #root > #best) then
                best = root
            end
        end
        if best then
            return best
        end
    end
    return vim.fs.root(path or vim.uv.cwd(), { { ".git", "lua" } }) or vim.uv.cwd()
end

---@param buf? integer
function M.get(buf)
    buf = (buf == nil or buf == 0) and vim.api.nvim_get_current_buf() or buf
    cache[buf] = cache[buf] or detect(buf)
    return cache[buf]
end

---@param buf? integer
function M.git(buf)
    local root = M.get(buf)
    return vim.fs.root(root, ".git") or root
end

return M
