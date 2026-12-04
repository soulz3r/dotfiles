return {
	"soulz3r/yap.nvim",
	lazy = false,
	dependencies = {
		"nvim-telescope/telescope.nvim",
		"nvim-telescope/telescope-project.nvim",
	},
	config = function()
		require("yap").setup({
			projects_dir = (vim.env.PROJECTS_DIR and vim.env.PROJECTS_DIR ~= "" and vim.env.PROJECTS_DIR) or vim.fn.expand("~/Projects"),
			keymaps = true,
			tests = {
				enabled = true,
			},
			cmake = {
				enabled = true,
			},
			highlights = {},
		})
	end,
}
