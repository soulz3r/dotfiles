return {
	{
		"chomosuke/typst-preview.nvim",
		ft = "typst",
		version = "1.*",
		build = function() require("typst-preview").update() end,
		opts = {
			debug = false,
			dependencies_bin = {
				["tinymist"] = "tinymist",
				["websocat"] = "websocat",
			},
		},
		keys = {
			{ "<leader>tp", "<cmd>TypstPreview<CR>", ft = "typst", desc = "Start Typst preview" },
			{ "<leader>tP", "<cmd>TypstPreviewStop<CR>", ft = "typst", desc = "Stop Typst preview" },
		},
	},
}
