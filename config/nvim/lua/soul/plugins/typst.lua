return {
	{
		"chomosuke/typst-preview.nvim",
		ft = "typst",
		version = "1.*",
		build = function() require("typst-preview").update() end,
		opts = {
			debug = false,
			dependencies_bin = {
				tinymist = "tinymist",
				websocat = "websocat",
			},
		},
		config = function(_, opts)
			require("typst-preview").setup(opts)
			vim.api.nvim_create_user_command("TypstCompile", function()
				local file = vim.api.nvim_buf_get_name(0)
				if file == "" then
					vim.notify("Save the Typst buffer before compiling", vim.log.levels.WARN)
					return
				end
				local typst = vim.fn.exepath("typst")
				if typst == "" then
					vim.notify("typst is not installed or not on PATH", vim.log.levels.ERROR)
					return
				end
				vim.system({ typst, "compile", file }, { text = true }, function(result)
					vim.schedule(function()
						if result.code == 0 then
							vim.notify("Compiled " .. vim.fn.fnamemodify(file, ":t:r") .. ".pdf", vim.log.levels.INFO)
						else
							vim.notify(result.stderr and result.stderr ~= "" and result.stderr or "Typst compilation failed", vim.log.levels.ERROR)
						end
					end)
				end)
			end, { desc = "Compile current Typst document to PDF" })
		end,
		keys = {
			{ "<leader>tC", "<cmd>TypstCompile<CR>", ft = "typst", desc = "Compile Typst document" },
			{ "<leader>tP", "<cmd>TypstPreview<CR>", ft = "typst", desc = "Start Typst preview" },
			{ "<leader>tS", "<cmd>TypstPreviewStop<CR>", ft = "typst", desc = "Stop Typst preview" },
		},
	},
}
