return {
	{
		"neovim/nvim-lspconfig",
		event = { "BufReadPre", "BufNewFile" },
		dependencies = { "hrsh7th/cmp-nvim-lsp" },
		config = function()
			local capabilities = require("cmp_nvim_lsp").default_capabilities()
			capabilities.textDocument.foldingRange = {
				dynamicRegistration = false,
				lineFoldingOnly = true,
			}

			local on_attach = function(_, bufnr)
				local map = function(lhs, rhs, desc)
					vim.keymap.set("n", lhs, rhs, { buffer = bufnr, desc = desc, silent = true })
				end

				map("gd", vim.lsp.buf.definition, "Go to definition")
				map("gD", vim.lsp.buf.declaration, "Go to declaration")
				map("gr", vim.lsp.buf.references, "Find references")
				map("gi", vim.lsp.buf.implementation, "Go to implementation")
				map("K", vim.lsp.buf.hover, "Hover documentation")

				map("<leader>ld", vim.lsp.buf.definition, "Go to definition")
				map("<leader>lD", vim.lsp.buf.declaration, "Go to declaration")
				map("<leader>li", vim.lsp.buf.implementation, "Go to implementation")
				map("<leader>lr", vim.lsp.buf.references, "Find references")
				map("<leader>lh", vim.lsp.buf.hover, "Hover documentation")
				map("<leader>ls", vim.lsp.buf.signature_help, "Signature help")
				map("<leader>lt", vim.lsp.buf.type_definition, "Go to type definition")
				map("<leader>la", vim.lsp.buf.code_action, "Code action")
				map("<leader>lR", vim.lsp.buf.rename, "Rename symbol")
				map("<leader>lf", function() vim.lsp.buf.format({ async = true }) end, "Format buffer")
				map("<leader>lw", vim.lsp.buf.workspace_symbol, "Workspace symbols")
				map("<leader>lS", vim.lsp.buf.document_symbol, "Document symbols")
				map("<leader>lo", vim.diagnostic.open_float, "Show diagnostics")
			end

			local servers = {
				clangd = {
					cmd = { "clangd", "--background-index", "--clang-tidy", "--header-insertion=iwyu" },
					init_options = { clangdFileStatus = true },
				},
				lua_ls = {
					settings = {
						Lua = {
							diagnostics = { globals = { "vim" } },
							workspace = { checkThirdParty = false },
							telemetry = { enable = false },
						},
					},
				},
				pyright = {},
				rust_analyzer = {},
				ts_ls = {},
				tinymist = {},
				gdscript = {},
			}

			for name, config in pairs(servers) do
				config.capabilities, config.on_attach = capabilities, on_attach
				vim.lsp.config(name, config)
				vim.lsp.enable(name)
			end

			vim.diagnostic.config({
				underline = true,
				update_in_insert = false,
				severity_sort = true,
				virtual_text = { spacing = 2, source = "if_many" },
				float = { border = "rounded", source = true },
				signs = true,
			})
		end,
	},
}
