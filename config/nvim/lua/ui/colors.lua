local M = {}

local function koda_palette()
	local ok, koda = pcall(require, "koda")
	if not ok then return nil end

	local palette_ok, palette = pcall(koda.get_palette, "dark")
	if not palette_ok then return nil end
	return palette
end

function M.apply()
	if vim.g.colors_name ~= "koda" and vim.g.colors_name ~= "koda-dark" then
		return
	end

	local c = koda_palette()
	if not c then return end

	local highlights = {
		NormalFloat = { fg = c.fg, bg = c.bg },
		FloatBorder = { fg = c.border, bg = c.bg },
		FloatTitle = { fg = c.green, bg = c.bg, bold = true },
		FloatFooter = { fg = c.dim, bg = c.bg },
		WinSeparator = { fg = c.line, bg = c.bg },
		WinBar = { fg = c.fg, bg = c.bg },
		WinBarNC = { fg = c.dim, bg = c.bg },
		CursorLine = { bg = c.line },
		Visual = { bg = c.line },

		Pmenu = { fg = c.fg, bg = c.bg },
		PmenuSel = { fg = c.bg, bg = c.highlight, bold = true },
		PmenuSbar = { bg = c.line },
		PmenuThumb = { bg = c.dim },

		WhichKeyNormal = { fg = c.fg, bg = c.bg },
		WhichKeyBorder = { fg = c.border, bg = c.bg },
		WhichKeyTitle = { fg = c.green, bg = c.bg, bold = true },
		WhichKeyDesc = { fg = c.fg },
		WhichKeyGroup = { fg = c.cyan, bold = true },
		WhichKeySeparator = { fg = c.line },
		WhichKeyValue = { fg = c.dim },

		TelescopeNormal = { fg = c.fg, bg = c.bg },
		TelescopeBorder = { fg = c.border, bg = c.bg },
		TelescopeTitle = { fg = c.green, bg = c.bg, bold = true },
		TelescopePromptNormal = { fg = c.fg, bg = c.bg },
		TelescopePromptBorder = { fg = c.border, bg = c.bg },
		TelescopePromptTitle = { fg = c.green, bg = c.bg, bold = true },
		TelescopeResultsNormal = { fg = c.fg, bg = c.bg },
		TelescopeResultsBorder = { fg = c.border, bg = c.bg },
		TelescopeResultsTitle = { fg = c.green, bg = c.bg, bold = true },
		TelescopePreviewNormal = { fg = c.fg, bg = c.bg },
		TelescopePreviewBorder = { fg = c.border, bg = c.bg },
		TelescopePreviewTitle = { fg = c.green, bg = c.bg, bold = true },
		TelescopeSelection = { fg = c.fg, bg = c.line, bold = true },
		TelescopeSelectionCaret = { fg = c.green, bg = c.line },
		TelescopeMatching = { fg = c.highlight, bold = true },

		MiniFilesBorder = { fg = c.border, bg = c.bg },
		MiniFilesTitle = { fg = c.green, bg = c.bg, bold = true },
		MiniFilesDirectory = { fg = c.cyan, bg = c.bg },
		MiniFilesFile = { fg = c.fg, bg = c.bg },
		MiniFilesNormal = { fg = c.fg, bg = c.bg },
		MiniFilesCursorLine = { bg = c.line },
		MiniNotifyBorder = { fg = c.border, bg = c.bg },
		MiniNotifyNormal = { fg = c.fg, bg = c.bg },
		MiniNotifyTitle = { fg = c.green, bg = c.bg, bold = true },

		DiagnosticFloating = { fg = c.fg, bg = c.bg },
		DiagnosticFloatingError = { fg = c.danger, bg = c.bg },
		DiagnosticFloatingWarn = { fg = c.warning, bg = c.bg },
		DiagnosticFloatingInfo = { fg = c.info, bg = c.bg },
		DiagnosticFloatingHint = { fg = c.success, bg = c.bg },
	}

	for group, options in pairs(highlights) do
		vim.api.nvim_set_hl(0, group, options)
	end
end

function M.setup()
	local group = vim.api.nvim_create_augroup("CVIMThemeHighlights", { clear = true })
	vim.api.nvim_create_autocmd("ColorScheme", {
		group = group,
		callback = M.apply,
	})
	M.apply()
end

return M
