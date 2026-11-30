-- snacks.nvim, set up once. Each Snacks module is configured by the feature
-- that owns it, before the module is first used.
require("pack").add({ "https://github.com/folke/snacks.nvim" })
require("snacks").setup()

local M = {}

---Merge options into the configuration of a Snacks module.
---@param module string
---@param opts table
function M.configure(module, opts) Snacks.config[module] = Snacks.config.merge(Snacks.config[module], opts) end

return M
