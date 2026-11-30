local M = {}

function M.setup()
	require("ui.float").setup()
	require("ui.statusline").setup()
	require("ui.options").setup()
	require("ui.diagnostics").setup()
	require("ui.messages").setup()
	require("ui.colors").setup()
end

return M
