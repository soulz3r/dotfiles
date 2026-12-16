local M = {}

local namespace = vim.api.nvim_create_namespace("CVIMEyeliner")
local highlight_group = vim.api.nvim_create_augroup("CVIMEyeliner", { clear = true })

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

local function find_targets(buf, motion)
	local cursor = vim.api.nvim_win_get_cursor(0)
	local row = cursor[1] - 1
	local cursor_col = cursor[2]
	local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]

	if not line then
		return
	end

	local targets = {}
	local seen = {}
	local char_count = vim.fn.strchars(line)
	local cursor_index = vim.fn.charidx(line, cursor_col)
	local forward = motion == "f" or motion == "t"

	-- Start next to the cursor and walk in the same direction as the motion.
	-- Keeping the first occurrence of each character prevents duplicate targets.
	local first_index = forward and cursor_index + 1 or cursor_index - 1
	local last_index = forward and char_count - 1 or 0
	local step = forward and 1 or -1

	for index = first_index, last_index, step do
		local char = vim.fn.strcharpart(line, index, 1)

		if char ~= "" and not seen[char] then
			seen[char] = true

			local col = vim.fn.byteidx(line, index)
			targets[#targets + 1] = {
				first = col,
				last = col + #char,
			}
		end
	end

	return row, targets
end

local function highlight_targets(buf, motion)
	local row, targets = find_targets(buf, motion)

	clear(buf)

	if not row or not targets then
		return
	end

	for index, target in ipairs(targets) do
		vim.api.nvim_buf_set_extmark(buf, namespace, row, target.first, {
			end_row = row,
			end_col = target.last,
			hl_group = index == 1 and "EyelinerPrimary" or "EyelinerSecondary",
			priority = 150,
		})
	end

	-- getcharstr() waits for the next key. Force the preview to render first.
	vim.cmd("redraw!")
end

local function motion_mapping(motion)
	return function()
		local buf = vim.api.nvim_get_current_buf()
		local count = vim.v.count

		highlight_targets(buf, motion)

		local char = vim.fn.getcharstr()

		-- Remove the preview as soon as the target key is received.
		clear(buf)

		if char == "" or char:byte() == 27 or vim.fn.strchars(char) ~= 1 then
			return
		end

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

	vim.api.nvim_create_autocmd({ "BufLeave", "InsertEnter", "CursorMoved" }, {
		group = highlight_group,
		callback = function(args)
			clear(args.buf)
		end,
	})

	for _, motion in ipairs({ "f", "F", "t", "T" }) do
		vim.keymap.set("n", motion, motion_mapping(motion), {
			noremap = true,
			silent = true,
			desc = "Highlight available character targets and move",
		})
	end
end

return M
