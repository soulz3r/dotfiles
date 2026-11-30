local M = {}

function M.setup()
	require("soul.ui.float").setup()
	require("soul.ui.options").setup()
	require("soul.ui.diagnostics").setup()
	require("soul.ui.messages").setup()
	require("soul.ui.colors").setup()
end

return M
