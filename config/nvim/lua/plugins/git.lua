return {
	{ "lewis6991/gitsigns.nvim", event = { "BufReadPre", "BufNewFile" }, opts = {
		signs = { add = { text = "│" }, change = { text = "│" }, delete = { text = "_" }, topdelete = { text = "‾" }, changedelete = { text = "~" }, untracked = { text = "┆" } },
		on_attach = function(bufnr)
			local gs = package.loaded.gitsigns
			local map = function(mode, lhs, rhs, desc)
				vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc, silent = true })
			end

			-- Keep every Git action under <leader>g.
			map("n", "<leader>gn", function() gs.nav_hunk("next") end, "Next Git hunk")
			map("n", "<leader>gN", function() gs.nav_hunk("prev") end, "Previous Git hunk")
			map("n", "<leader>gp", gs.preview_hunk, "Preview Git hunk")
			map("n", "<leader>gs", gs.stage_hunk, "Stage Git hunk")
			map("x", "<leader>gs", function()
				gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
			end, "Stage selected lines")

			map("n", "<leader>gu", gs.undo_stage_hunk, "Undo staged hunk")
			map("n", "<leader>gr", gs.reset_hunk, "Reset Git hunk")
			map("x", "<leader>gr", function()
				gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
			end, "Reset selected lines")
			map("n", "<leader>gR", gs.reset_buffer, "Reset Git buffer")
			map("n", "<leader>gl", gs.blame_line, "Blame current line")
			map("n", "<leader>gd", gs.diffthis, "Diff against Git index")
		end,
	} },
	{ "sindrets/diffview.nvim", cmd = { "DiffviewOpen", "DiffviewFileHistory" }, dependencies = { "nvim-lua/plenary.nvim" } },
}
