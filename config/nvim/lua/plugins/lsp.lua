return {
	{
		"neovim/nvim-lspconfig",
		event = { "BufReadPre", "BufNewFile" },
		dependencies = { "saghen/blink.cmp" },
		config = function()
			local capabilities = require("blink.cmp").get_lsp_capabilities()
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
				map("<leader>lf", function()
					vim.lsp.buf.format({ async = true })
				end, "Format buffer")
				map("<leader>lw", vim.lsp.buf.workspace_symbol, "Workspace symbols")
				map("<leader>lS", function()
					require("telescope.builtin").lsp_document_symbols()
				end, "Document symbols")
				map("<leader>lo", vim.diagnostic.open_float, "Show diagnostics")
			end

			local servers = {
				bashls = {},
				clangd = {
					cmd = { "clangd", "--background-index", "--clang-tidy" },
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
				markdown_oxide = { capabilities = capabilities },
			}

			for name, config in pairs(servers) do
				config.capabilities, config.on_attach = capabilities, on_attach
				vim.lsp.config(name, config)
				vim.lsp.enable(name)
			end
		end,
	},
}
