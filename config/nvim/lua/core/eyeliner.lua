local M = {}

local namespace = vim.api.nvim_create_namespace("CVIMEyeliner")
local highlight_group = vim.api.nvim_create_augroup("CVIMEyeliner", { clear = true })
local generation = 0

local function set_highlights()
	vim.api.nvim_set_hl(0, "EyelinerPrimary", {
		fg = "#D6B486",
		bold = true,
	})
	vim.api.nvim_set_hl(0, "EyelinerSecondary", {
		fg = "#53665A",
	})
end

local function clear(buf)
	if vim.api.nvim_buf_is_valid(buf) then
		vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
	end
end

local function find_targets(buf, motion, char)
	local row = vim.api.nvim_win_get_cursor(0)[1] - 1
	local cursor_col = vim.api.nvim_win_get_cursor(0)[2]
	local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]

	if not line then
		return
	end

	local targets = {}
	local start = 1
	local forward = motion == "f" or motion == "t"

	while true do
		local first, last = line:find(char, start, true)

		if not first then
			break
		end

		local col = first - 1
		if (forward and col > cursor_col) or (not forward and col < cursor_col) then
			targets[#targets + 1] = { first = col, last = last }
		end

		start = last + 1
	end

	if not forward then
		table.sort(targets, function(a, b)
			return a.first > b.first
		end)
	end

	return row, targets
end

local function highlight_targets(motion, char)
	local buf = vim.api.nvim_get_current_buf()
	local row, targets = find_targets(buf, motion, char)

	if not row or not targets or #targets == 0 then
		return
	end

	generation = generation + 1
	local current_generation = generation

	clear(buf)

	for index, target in ipairs(targets) do
		vim.api.nvim_buf_set_extmark(buf, namespace, row, target.first, {
			end_row = row,
			end_col = target.last,
			hl_group = index == 1 and "EyelinerPrimary" or "EyelinerSecondary",
			priority = 150,
		})
	end

	vim.defer_fn(function()
		if generation == current_generation then
			clear(buf)
		end
	end, 700)
end

local function motion_mapping(motion)
	return function()
		local char = vim.fn.getcharstr()

		if char == "" or char:byte() == 27 or vim.fn.strchars(char) ~= 1 then
			return
		end

		highlight_targets(motion, char)

		local count = vim.v.count
		local prefix = count > 0 and tostring(count) or ""
		local keys = vim.api.nvim_replace_termcodes(prefix .. motion .. char, true, false, true)
		vim.api.nvim_feedkeys(keys, "n", false)
	end
end

function M.setup()
	set_highlights()

	vim.api.nvim_create_autocmd("ColorScheme", {
		group = highlight_group,
		callback = set_highlights,
	})

	vim.api.nvim_create_autocmd({ "BufLeave", "InsertEnter" }, {
		group = highlight_group,
		callback = function(args)
			generation = generation + 1
			clear(args.buf)
		end,
	})

	for _, motion in ipairs({ "f", "F", "t", "T" }) do
		vim.keymap.set("n", motion, motion_mapping(motion), {
			noremap = true,
			silent = true,
			desc = "Highlight character targets and move",
		})
	end
end

return M
