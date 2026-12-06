local M = {}

-- Keep the UI consistent without owning a palette. Every fallback links to
-- semantic highlight groups supplied by the active colorscheme.
local links = {
	-- Neovim windows and built-in completion.
	FloatBorder = "WinSeparator",
	FloatTitle = "Title",
	FloatFooter = "Comment",
	WinBar = "StatusLine",
	WinBarNC = "StatusLineNC",
	Pmenu = "NormalFloat",
	PmenuSel = "Visual",
	PmenuSbar = "Pmenu",
	PmenuThumb = "PmenuSel",

	-- Which-Key.
	WhichKeyNormal = "NormalFloat",
	WhichKeyBorder = "FloatBorder",
	WhichKeyTitle = "FloatTitle",
	WhichKeyDesc = "Normal",
	WhichKeyGroup = "Type",
	WhichKeySeparator = "WinSeparator",
	WhichKeyValue = "Comment",
	WhichKey = "NormalFloat",

	-- Telescope.
	TelescopeNormal = "NormalFloat",
	TelescopeBorder = "FloatBorder",
	TelescopeTitle = "FloatTitle",
	TelescopePromptNormal = "NormalFloat",
	TelescopePromptBorder = "FloatBorder",
	TelescopePromptTitle = "FloatTitle",
	TelescopeResultsNormal = "NormalFloat",
	TelescopeResultsBorder = "FloatBorder",
	TelescopeResultsTitle = "FloatTitle",
	TelescopePreviewNormal = "NormalFloat",
	TelescopePreviewBorder = "FloatBorder",
	TelescopePreviewTitle = "FloatTitle",
	TelescopeSelection = "PmenuSel",
	TelescopeSelectionCaret = "PmenuSel",
	TelescopeMatching = "Search",

	-- Mini.nvim.
	MiniFilesNormal = "NormalFloat",
	MiniFilesBorder = "FloatBorder",
	MiniFilesTitle = "FloatTitle",
	MiniFilesDirectory = "Directory",
	MiniFilesFile = "Normal",
	MiniFilesCursorLine = "CursorLine",
	MiniFilesTitleFocused = "Title",
	MiniNotifyNormal = "NormalFloat",
	MiniNotifyBorder = "FloatBorder",
	MiniNotifyTitle = "FloatTitle",
	MiniIndentscopeSymbol = "NonText",
	MiniIndentscopeSymbolOff = "Comment",

	-- MiniIcons.
	MiniIconsAzure = "DiagnosticInfo",
	MiniIconsBlue = "Function",
	MiniIconsCyan = "Special",
	MiniIconsGreen = "String",
	MiniIconsGrey = "Comment",
	MiniIconsOrange = "Constant",
	MiniIconsPurple = "Statement",
	MiniIconsRed = "DiagnosticError",
	MiniIconsYellow = "DiagnosticWarn",

	-- Completion menus and documentation.
	CmpPmenu = "Pmenu",
	CmpSel = "PmenuSel",
	CmpBorder = "FloatBorder",
	CmpDoc = "NormalFloat",
	CmpDocBorder = "FloatBorder",
	CmpItemAbbr = "Normal",
	CmpItemAbbrMatch = "Search",
	CmpItemAbbrMatchFuzzy = "Search",
	CmpItemKind = "Type",
	CmpItemMenu = "Comment",

	-- Trouble, Dressing, and debugger UI.
	TroubleNormal = "NormalFloat",
	TroubleNormalNC = "NormalFloat",
	TroubleCount = "DiagnosticInfo",
	TroubleCode = "Comment",
	TroubleSource = "Comment",
	TroubleText = "Normal",
	TroubleFoldIcon = "Comment",
	DressingInput = "NormalFloat",
	DressingInputBorder = "FloatBorder",
	DressingInputTitle = "FloatTitle",
	DressingSelect = "NormalFloat",
	DressingSelectBorder = "FloatBorder",
	DapUIFloatNormal = "NormalFloat",
	DapUIFloatBorder = "FloatBorder",
	DapUIWinBar = "WinBar",
	DapUIWinBarNC = "WinBarNC",
	DapUIScope = "Identifier",
	DapUIType = "Type",
	DapUIValue = "Constant",
	DapUIVariable = "Normal",
	DapUIModifiedValue = "DiffChange",
	DapUIDecoration = "Special",
	DapUIThread = "DiagnosticInfo",
	DapUIStoppedThread = "DiagnosticOk",
	DapUIFrameName = "Title",
	DapUISource = "Directory",
	DapUIBreakpointsCurrentLine = "DiffAdd",
	DapUIBreakpointsLine = "LineNr",
	DapUIBreakpointsInfo = "DiagnosticInfo",
	DapUIBreakpointsPath = "Directory",
	DapUIBreakpointsDisabledLine = "Comment",
	DapUICurrentFrameName = "Title",

	-- Dashboard and Markdown UI.
	AlphaHeader = "Title",
	AlphaButtons = "Normal",
	AlphaShortcut = "Special",
	AlphaFooter = "Comment",
	RenderMarkdownH1 = "Title",
	RenderMarkdownH2 = "Title",
	RenderMarkdownH3 = "Title",
	RenderMarkdownH4 = "Title",
	RenderMarkdownCode = "String",
	RenderMarkdownQuote = "Comment",
	RenderMarkdownBullet = "Special",
	RenderMarkdownChecked = "DiagnosticOk",
	RenderMarkdownUnchecked = "DiagnosticWarn",
}

local function is_unset(group)
	local ok, current = pcall(vim.api.nvim_get_hl, 0, {
		name = group,
		link = true,
	})

	return not ok or next(current) == nil
end

-- Remove background colors while preserving foregrounds and other attributes.
local transparent_groups = {
	-- Editor.
	"Normal",
	"NormalNC",
	"SignColumn",
	"EndOfBuffer",
	"FoldColumn",
	"LineNr",
	"CursorLineNr",
	"CursorLine",
	"CursorColumn",
	"ColorColumn",
	"NonText",
	"Whitespace",

	-- Floating windows.
	"NormalFloat",
	"FloatBorder",
	"FloatTitle",
	"FloatFooter",

	-- Completion menus.
	"Pmenu",
	"PmenuSel",
	"PmenuSbar",
	"PmenuThumb",

	-- Status and tab lines.
	"StatusLine",
	"StatusLineNC",
	"WinBar",
	"WinBarNC",
	"TabLine",
	"TabLineFill",
	"TabLineSel",

	-- Splits.
	"WinSeparator",
	"VertSplit",

	-- Which-Key.
	"WhichKeyNormal",

	-- Telescope.
	"TelescopeNormal",
	"TelescopePromptNormal",
	"TelescopeResultsNormal",
	"TelescopePreviewNormal",

	-- Mini.nvim.
	"MiniFilesNormal",
	"MiniNotifyNormal",

	-- Completion plugins.
	"CmpPmenu",
	"CmpDoc",

	-- Trouble and debugger.
	"TroubleNormal",
	"TroubleNormalNC",
	"DapUIFloatNormal",

	-- Dressing.
	"DressingInput",
	"DressingSelect",
}

local function make_backgrounds_transparent()
	for _, group in ipairs(transparent_groups) do
		local ok, highlight = pcall(vim.api.nvim_get_hl, 0, {
			name = group,
			link = false,
		})

		if ok then
			highlight.bg = nil
			highlight.ctermbg = nil

			pcall(vim.api.nvim_set_hl, 0, group, highlight)
		end
	end
end

function M.apply()
	for group, target in pairs(links) do
		if is_unset(group) then
			pcall(vim.api.nvim_set_hl, 0, group, {
				link = target,
			})
		end
	end

	make_backgrounds_transparent()
end

function M.setup()
	local group = vim.api.nvim_create_augroup("CVIMThemeHighlights", {
		clear = true,
	})

	-- Reapply after every colorscheme change.
	vim.api.nvim_create_autocmd("ColorScheme", {
		group = group,
		callback = M.apply,
	})

	-- Reapply after lazy-loaded UI plugins initialize.
	vim.api.nvim_create_autocmd("User", {
		group = group,
		pattern = {
			"VeryLazy",
			"LazyLoad",
		},
		callback = M.apply,
	})

	M.apply()
end

return M

