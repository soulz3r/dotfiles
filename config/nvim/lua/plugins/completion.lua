return {
	{
		"saghen/blink.cmp",
		event = { "BufReadPre", "BufNewFile" },
		dependencies = { "rafamadriz/friendly-snippets" },
		version = "1.*",
		opts = {
			keymap = {
				preset = "default",
				["<C-b>"] = { "scroll_documentation_up", "fallback" },
				["<C-f>"] = { "scroll_documentation_down", "fallback" },
			},
			completion = {
				ghost_text = { enabled = false },
				menu = { border = "rounded" },
				documentation = {
					auto_show = true,
					window = { border = "rounded" },
				},
				accept = {
					auto_brackets = { enabled = true },
				},
				trigger = {
					show_on_keyword = true,
					show_on_trigger_character = true,
				},
			},
			appearance = {
				nerd_font_variant = "nerd",
			},
			sources = {
				default = { "lsp", "path", "snippets", "buffer" },
			},
			cmdline = {
				completion = {
					menu = { auto_show = true },
				},
				sources = { "cmdline", "buffer" },
			},
			signature = {
				enabled = true,
				window = {
					border = "rounded",
					show_documentation = true,
				},
			},
			fuzzy = { implementation = "prefer_rust_with_warning" },
		},
		opts_extend = { "sources.default" },
	},
}
