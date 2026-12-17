local M = {}

local namespace = vim.api.nvim_create_namespace("MinMaxInsertIndent")
local state = nil

local function clear(buf)
	if vim.api.nvim_buf_is_valid(buf) then
		vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
	end
end

local function update(buf)
	if not state or state.changed or state.buf ~= buf then return end
	if not vim.api.nvim_buf_is_valid(buf) then return end

	local row, col = unpack(vim.api.nvim_win_get_cursor(0))
	row = row - 1

	local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ""

	clear(buf)

	if #line == 0 then
		vim.api.nvim_buf_set_extmark(buf, namespace, row, 0, {
			line_hl_group = "MinMaxInsertIndent",
			priority = 200,
		})
		return
	end

	local end_col = math.min(col < #line and col + 1 or col, #line)

	if end_col > 0 then
		vim.api.nvim_buf_set_extmark(buf, namespace, row, 0, {
			end_row = row,
			end_col = end_col,
			hl_group = "MinMaxInsertIndent",
			hl_mode = "combine",
			priority = 200,
		})
	end
end

local function stop(buf)
	if not state or state.buf ~= buf then return end
	state.changed = true
	clear(buf)
end

function M.setup()
	local group = vim.api.nvim_create_augroup("MinMaxInsertIndent", { clear = true })

	vim.api.nvim_create_autocmd("InsertEnter", {
		group = group,
		callback = function(args)
			state = { buf = args.buf, changed = false }
			vim.schedule(function()
				update(args.buf)
			end)
		end,
	})

	vim.api.nvim_create_autocmd("CursorMovedI", {
		group = group,
		callback = function(args)
			update(args.buf)
		end,
	})

	-- Stop only when the user types a character, not when o/O changes the buffer.
	vim.api.nvim_create_autocmd("InsertCharPre", {
		group = group,
		callback = function(args)
			stop(args.buf)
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
