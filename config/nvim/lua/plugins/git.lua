return {
	{ "lewis6991/gitsigns.nvim", event = { "BufReadPre", "BufNewFile" }, opts = {
		signs = { add = { text = "│" }, change = { text = "│" }, delete = { text = "_" }, topdelete = { text = "‾" }, changedelete = { text = "~" }, untracked = { text = "┆" } },
		on_attach = function(bufnr)
			local gs = package.loaded.gitsigns
			local map = function(lhs, rhs, desc) vim.keymap.set("n", lhs, rhs, { buffer = bufnr, desc = desc }) end
			map("]c", gs.next_hunk, "Next Git hunk"); map("[c", gs.prev_hunk, "Previous Git hunk")
			map("<leader>hp", gs.preview_hunk, "Preview Git hunk"); map("<leader>hr", gs.reset_hunk, "Reset Git hunk")
			map("<leader>hs", gs.stage_hunk, "Stage Git hunk"); map("<leader>hb", gs.blame_line, "Blame line")
		end,
	} },
	{ "sindrets/diffview.nvim", cmd = { "DiffviewOpen", "DiffviewFileHistory" }, dependencies = { "nvim-lua/plenary.nvim" } },
}
