return {
	{
		"neovim/nvim-lspconfig",
		event = { "BufReadPre", "BufNewFile" },
		dependencies = { "hrsh7th/cmp-nvim-lsp" },
		config = function()
			local capabilities = require("cmp_nvim_lsp").default_capabilities()
			local on_attach = function(_, bufnr)
				local map = function(lhs, rhs, desc)
					vim.keymap.set("n", lhs, rhs, { buffer = bufnr, desc = desc, silent = true })
				end
				map("gd", vim.lsp.buf.definition, "Go to definition")
				map("gD", vim.lsp.buf.declaration, "Go to declaration")
				map("gr", vim.lsp.buf.references, "Find references")
				map("gi", vim.lsp.buf.implementation, "Go to implementation")
				map("K", vim.lsp.buf.hover, "Hover documentation")
				map("<leader>rn", vim.lsp.buf.rename, "Rename symbol")
				map("<leader>ca", vim.lsp.buf.code_action, "Code action")
				map("<leader>lf", function() vim.lsp.buf.format({ async = true }) end, "Format buffer")
			end
			local servers = {
				clangd = { cmd = { "clangd", "--background-index", "--clang-tidy", "--header-insertion=iwyu" }, init_options = { clangdFileStatus = true } },
				lua_ls = { settings = { Lua = { diagnostics = { globals = { "vim" } }, workspace = { checkThirdParty = false }, telemetry = { enable = false } } } },
				pyright = {}, rust_analyzer = {}, ts_ls = {},
			}
			for name, config in pairs(servers) do
				config.capabilities, config.on_attach = capabilities, on_attach
				vim.lsp.config(name, config)
				vim.lsp.enable(name)
			end
			vim.diagnostic.config({ underline = true, update_in_insert = false, severity_sort = true, virtual_text = { spacing = 2, source = "if_many" }, float = { border = "rounded", source = true }, signs = true })
		end,
	},
}
