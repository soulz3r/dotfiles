local function setup(module)
	return function() require("soul.core.helpers.mini." .. module).setup() end
end
return {
	{
		"nvim-mini/mini.files",
		dependencies = { "nvim-mini/mini.icons" },
		keys = {
			{ "<leader>e", function() require("mini.files").open(vim.fn.getcwd()) end, desc = "Open Mini.files" },
		},
		config = setup("files"),
	},
	{ "nvim-mini/mini.icons", event = "VeryLazy", config = function() require("mini.icons").setup() end },
	{ "nvim-mini/mini.pairs", event = "VeryLazy", config = function() require("mini.pairs").setup() end },
	{ "nvim-mini/mini.ai", event = "VeryLazy", config = function() require("mini.ai").setup() end },
	{ "nvim-mini/mini.surround", event = "VeryLazy", config = function() require("mini.surround").setup() end },
	{ "nvim-mini/mini.move", event = "VeryLazy", config = function() require("mini.move").setup() end },
	{ "nvim-mini/mini.indentscope", event = "VeryLazy", config = function() require("mini.indentscope").setup({ symbol = "│" }) end },
}
