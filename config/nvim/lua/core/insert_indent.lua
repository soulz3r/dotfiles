local M = {}

local namespace = vim.api.nvim_create_namespace("MinMaxInsertIndent")
local state = nil

local function clear(buf)
	if buf and vim.api.nvim_buf_is_valid(buf) then
		vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
	end
end

local function current_row()
	return vim.api.nvim_win_get_cursor(0)[1] - 1
end

--- Only flash when the entire line is pure whitespace (auto-indent).
--- Never highlight lines that already contain real text.
local function highlight_indent(buf, row)
	if not vim.api.nvim_buf_is_valid(buf) then
		return false
	end

	local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ""

	-- Strict: whole line must be whitespace.
	if line == "" or not line:match("^%s+$") then
		clear(buf)
		return false
	end

	clear(buf)
	vim.api.nvim_buf_set_extmark(buf, namespace, row, 0, {
		end_row = row,
		end_col = #line,
		hl_group = "MinMaxInsertIndent",
		hl_mode = "combine",
		priority = 200,
	})
	return true
end

function M.setup()
	local group = vim.api.nvim_create_augroup("MinMaxInsertIndent", { clear = true })

	vim.api.nvim_create_autocmd("InsertEnter", {
		group = group,
		callback = function(args)
			state = {
				buf = args.buf,
				row = current_row(),
				active = false,
			}
			clear(args.buf)
		end,
	})

	-- Row change in Insert mode = new line was created (Enter / o / O).
	-- Activate the flash only if that line is pure whitespace.
	vim.api.nvim_create_autocmd("TextChangedI", {
		group = group,
		callback = function(args)
			if not state or state.buf ~= args.buf then
				return
			end

			local row = current_row()
			if row ~= state.row then
				state.active = highlight_indent(args.buf, row)
			end
			state.row = row
		end,
	})

	-- Keep the flash only while the cursor stays on the pure-indent line.
	vim.api.nvim_create_autocmd("CursorMovedI", {
		group = group,
		callback = function(args)
			if not state or state.buf ~= args.buf or not state.active then
				return
			end

			local row = current_row()
			if row ~= state.row then
				state.active = false
				clear(args.buf)
				state.row = row
				return
			end

			-- Re-validate in case content changed without a row change.
			state.active = highlight_indent(args.buf, row)
		end,
	})

	-- Kill the flash as soon as a real character is typed.
	-- Do NOT clear for Enter itself (\r / \n); TextChangedI will re-apply
	-- the highlight on the newly created pure-whitespace line.
	vim.api.nvim_create_autocmd("InsertCharPre", {
		group = group,
		callback = function(args)
			if not state or state.buf ~= args.buf then
				return
			end
			local char = vim.v.char
			if char == "\r" or char == "\n" then
				return
			end
			state.active = false
			clear(args.buf)
		end,
	})

	vim.api.nvim_create_autocmd({ "InsertLeave", "BufLeave" }, {
		group = group,
		callback = function(args)
			clear(args.buf)
			if state and state.buf == args.buf then
				state = nil
			end
		end,
	})
end

return M
