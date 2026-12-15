local M = {}

local state = vim.g.dotfiles_statusline_state
if type(state) ~= "table" then
	state = { active = false }
end

local update_pending = false

local function update()
	update_pending = false

	local should_hide = false

	for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
		for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
			local config = vim.api.nvim_win_get_config(win)

			if config.relative ~= "" then
				local buf = vim.api.nvim_win_get_buf(win)

				if vim.api.nvim_buf_is_valid(buf) then
					local filetype = vim.bo[buf].filetype
					local readonly = not vim.bo[buf].modifiable

					if filetype == "minifiles" or readonly then
						should_hide = true
						break
					end
				end
			end
		end

		if should_hide then
			break
		end
	end

	if should_hide and not state.active then
		state.laststatus = vim.o.laststatus
		state.active = true
		vim.g.dotfiles_statusline_state = state
		vim.o.laststatus = 0
	elseif not should_hide and state.active then
		vim.o.laststatus = state.laststatus
		vim.g.dotfiles_statusline_state = nil
		state = { active = false }
	end
end

local function schedule_update()
	if update_pending then
		return
	end

	update_pending = true
	vim.schedule(update)
end

function M.setup()
	local group = vim.api.nvim_create_augroup("DotfilesFloatStatusline", { clear = true })

	vim.api.nvim_create_autocmd({
		"BufWinEnter",
		"BufWinLeave",
		"WinEnter",
		"WinClosed",
	}, {
		group = group,
		callback = schedule_update,
	})

	vim.api.nvim_create_autocmd("OptionSet", {
		group = group,
		pattern = "modifiable",
		callback = schedule_update,
	})

	vim.api.nvim_create_autocmd("User", {
		group = group,
		pattern = { "MiniFilesExplorerOpen", "MiniFilesExplorerClose" },
		callback = schedule_update,
	})

	schedule_update()
end

return M
