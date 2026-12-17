local dependencies = {
	"nvim-lua/plenary.nvim",
	"nvim-tree/nvim-web-devicons",
}

local has_make = vim.fn.executable("make") == 1 or vim.fn.executable("gmake") == 1
local has_compiler = vim.fn.executable("cc") == 1
	or vim.fn.executable("clang") == 1
	or vim.fn.executable("gcc") == 1

-- Keep the native sorter on systems with a build toolchain. Minimal Termux
-- profiles can still use Telescope's Lua sorter without compiling a plugin.
if has_make and has_compiler then
	table.insert(dependencies, {
		"nvim-telescope/telescope-fzf-native.nvim",
		build = function(plugin)
			local make
			if vim.uv.os_uname().sysname == "FreeBSD" then
				if vim.fn.executable("gmake") ~= 1 then
					error("GNU Make (gmake) is required to build telescope-fzf-native on FreeBSD. Run the dotfiles installer or install the gmake package.")
				end
				make = "gmake"
			else
				make = vim.fn.executable("gmake") == 1 and "gmake" or "make"
			end
			local output = vim.fn.system({ make, "-C", plugin.dir })
			if vim.v.shell_error ~= 0 then
				error("telescope-fzf-native build failed:\n" .. output)
			end
		end,
	})
end

return {
	{
		"nvim-telescope/telescope.nvim",
		dependencies = dependencies,
		cmd = "Telescope",
		keys = {
			{ "<leader>ff", "<cmd>Telescope find_files<CR>", desc = "Find files" },
			{ "<leader>fg", "<cmd>Telescope live_grep<CR>", desc = "Live grep" },
			{ "<leader>fs", "<cmd>Telescope grep_string<CR>", desc = "Search word under cursor" },
			{ "<leader>fb", "<cmd>Telescope buffers<CR>", desc = "Find buffers" },
			{ "<leader>fo", "<cmd>Telescope oldfiles<CR>", desc = "Recent files" },
			{ "<leader>fF", "<cmd>Telescope current_buffer_fuzzy_find<CR>", desc = "Search current buffer" },
			{ "<leader>fc", "<cmd>Telescope colorscheme<CR>", desc = "Colorschemes" },
			{ "<leader>fC", "<cmd>Telescope commands<CR>", desc = "Commands" },
			{ "<leader>fk", "<cmd>Telescope keymaps<CR>", desc = "Keymaps" },
			{ "<leader>fh", "<cmd>Telescope help_tags<CR>", desc = "Help tags" },
			{ "<leader>fp", "<cmd>Telescope builtin<CR>", desc = "Telescope pickers" },
			{ "<leader>fr", "<cmd>Telescope resume<CR>", desc = "Resume picker" },
			{ "<leader>fR", "<cmd>Telescope registers<CR>", desc = "Registers" },
			{ "<leader>fm", "<cmd>Telescope marks<CR>", desc = "Marks" },
			{ "<leader>fj", "<cmd>Telescope jumplist<CR>", desc = "Jump list" },
			{ "<leader>fO", "<cmd>Telescope vim_options<CR>", desc = "Neovim options" },
			{ "<leader>fH", "<cmd>Telescope highlights<CR>", desc = "Highlight groups" },
			{ "<leader>fA", "<cmd>Telescope autocommands<CR>", desc = "Autocommands" },
			{ "<leader>fT", "<cmd>Telescope filetypes<CR>", desc = "Filetypes" },
			{ "<leader>f:", "<cmd>Telescope command_history<CR>", desc = "Command history" },
			{ "<leader>f/", "<cmd>Telescope search_history<CR>", desc = "Search history" },
			{ "<leader>fq", "<cmd>Telescope quickfix<CR>", desc = "Quickfix list" },
			{ "<leader>fQ", "<cmd>Telescope quickfixhistory<CR>", desc = "Quickfix history" },
			{ "<leader>fl", "<cmd>Telescope loclist<CR>", desc = "Location list" },
		},
		config = function()
			local telescope = require("telescope")
			local actions = require("telescope.actions")
			telescope.setup({
				defaults = {
					sorting_strategy = "ascending",
					layout_strategy = "horizontal",
					layout_config = {
						width = 0.88,
						height = 0.82,
						prompt_position = "top",
						horizontal = {
							preview_width = 0.55,
						},
					},
					file_ignore_patterns = { "node_modules", "vendor", "build", "%.git" },
					path_display = { "smart" },
					mappings = {
						i = {
							["<C-k>"] = actions.move_selection_previous,
							["<C-j>"] = actions.move_selection_next,
							["<C-q>"] = actions.send_selected_to_qflist + actions.open_qflist,
							["<C-t>"] = require("trouble.sources.telescope").open,
						},
						n = { ["q"] = actions.close },
					},
				},
				extensions = {
					fzf = { fuzzy = true, override_generic_sorter = true, override_file_sorter = true, case_mode = "smart_case" },
				},
			})

			local fzf_library = vim.fn.stdpath("data")
				.. "/lazy/telescope-fzf-native.nvim/build/libfzf.so"
			-- The native extension is optional. A missing build artifact means
			-- Telescope should keep using its built-in Lua sorter.
			if vim.fn.filereadable(fzf_library) == 1 then
				local loaded, err = pcall(telescope.load_extension, "fzf")
				if not loaded then
					vim.notify(
						"Telescope FZF native library could not be loaded:\n" .. tostring(err),
						vim.log.levels.WARN,
						{ title = "MinMax Neovim" }
					)
				end
			end
		end,
	},
}
