local M = {}

function M.setup()
	vim.lsp.config("clangd", {
		cmd = { "clangd" },
		filetypes = { "c", "cpp", "objc", "objcpp" },
		root_markers = {
			"compile_commands.json",
			"compile_flags.txt",
			".clangd",
			".git",
		},
	})

	vim.lsp.enable("clangd")
end

return M
