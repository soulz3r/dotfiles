local M = { enabled = false }
local lifecycle = require("soul.core.lifecycle")

local function get_ui2()
	if vim.fn.has("nvim-0.12") ~= 1 then
		return nil, "Neovim 0.12 or newer is required"
	end
	local ok, ui2 = pcall(require, "vim._core.ui2")
	if not ok or type(ui2) ~= "table" or type(ui2.enable) ~= "function" then
		return nil, "Neovim UI2 is unavailable"
	end
	return ui2
end

local function configure_message_timeout(timeout)
	-- Neovim 0.13 moved UI2's message timeout from its Lua config
	-- into the global 'messagesopt' option.
	local items = vim.split(vim.o.messagesopt, ",", { plain = true })
	local updated = {}

	for _, item in ipairs(items) do
		if not item:match("^timeout:") then
			table.insert(updated, item)
		end
	end

	table.insert(updated, "timeout:" .. timeout)
	vim.o.messagesopt = table.concat(updated, ",")
end

function M.available()
	return get_ui2() ~= nil
end

function M.is_enabled()
	return M.enabled
end

function M.setup()
	return lifecycle.start("ui2", function()
		local ui2, err = get_ui2()
		if not ui2 then
			error(err)
		end

		local msg_config = { height = 0.35 }
		local original_messagesopt
		if vim.fn.has("nvim-0.13") == 1 then
			original_messagesopt = vim.o.messagesopt
			configure_message_timeout(2000)
		else
			-- Neovim 0.12 still accepts timeout in the UI2 Lua config.
			msg_config.timeout = 2000
		end

		-- UI2 owns the geometry and borders of its special message windows.
		local enabled, enable_error = pcall(ui2.enable, {
			enable = true,
			msg = {
				targets = "msg",
				msg = msg_config,
				pager = { height = 0.85 },
			},
		})
		if not enabled then
			if original_messagesopt ~= nil then
				vim.o.messagesopt = original_messagesopt
			end
			error("Could not enable Neovim UI2: " .. tostring(enable_error))
		end

		M.ui2 = ui2
		M.enabled = true
		return function()
			local ok, disable_error = pcall(ui2.enable, { enable = false })
			if original_messagesopt ~= nil then
				vim.o.messagesopt = original_messagesopt
			end
			M.enabled = false
			M.ui2 = nil
			if not ok then
				error("Could not disable Neovim UI2: " .. tostring(disable_error))
			end
		end
	end)
end

function M.restore()
	return lifecycle.stop("ui2")
end

return M
