local M = {}

local namespace = vim.api.nvim_create_namespace("MinMaxInsertIndent")
local state = nil

local function clear(buf)
	if vim.api.nvim_buf_is_valid(buf) then
		vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
	end
end

local function highlight_indent(buf, row)
	if not vim.api.nvim_buf_is_valid(buf) then return end

	local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ""
	local indent = line:match("^(%s+)")

	clear(buf)

	if not indent or #indent == 0 then
		if state then state.active = false end
		return
	end

	vim.api.nvim_buf_set_extmark(buf, namespace, row, 0, {
		end_row = row,
		end_col = #indent,
		hl_group = "MinMaxInsertIndent",
		hl_mode = "combine",
		priority = 200,
	})

	if state then state.active = true end
end

local function current_row()
	return vim.api.nvim_win_get_cursor(0)[1] - 1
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

	-- A row change in Insert mode identifies Enter creating a new line.
	-- Highlight only auto-inserted leading whitespace, never existing text.
	vim.api.nvim_create_autocmd("TextChangedI", {
		group = group,
		callback = function(args)
			if not state or state.buf ~= args.buf then return end

			local row = current_row()
			if row ~= state.row then
				state.active = false
				clear(args.buf)
				highlight_indent(args.buf, row)
			end
			state.row = row
		end,
	})

	vim.api.nvim_create_autocmd("CursorMovedI", {
		group = group,
		callback = function(args)
			if not state or state.buf ~= args.buf or not state.active then return end

			local row = current_row()
			if row ~= state.row then
				state.active = false
				clear(args.buf)
				state.row = row
				return
			end

			highlight_indent(args.buf, row)
		end,
	})

	vim.api.nvim_create_autocmd("InsertCharPre", {
		group = group,
		callback = function(args)
			if not state or state.buf ~= args.buf then return end
			state.active = false
			clear(args.buf)
		end,
	})

	vim.api.nvim_create_autocmd({ "InsertLeave", "BufLeave" }, {
		group = group,
		callback = function(args)
			clear(args.buf)
			if state and state.buf == args.buf then state = nil end
		end,
	})
end

return M
