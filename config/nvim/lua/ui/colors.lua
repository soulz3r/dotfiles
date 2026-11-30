local M = {}

-- Keep the UI consistent without owning a palette. Every fallback links to
-- semantic highlight groups supplied by the active colorscheme, so :Theme,
-- Telescope's colorscheme picker, and :colorscheme all use the same colors.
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

	-- MiniIcons uses a fixed semantic palette. These are fallbacks only;
	-- MiniIcons' own theme-aware links take precedence when already defined.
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

	-- Bufferline. Surface backgrounds are forced to Normal below so the bar
	-- blends into the editor; semantic foregrounds and status indicators remain.
	BufferLineFill = "Normal",
	BufferLineBackground = "Normal",
	BufferLineBuffer = "Normal",
	BufferLineBufferVisible = "Normal",
	BufferLineBufferSelected = "Normal",
	BufferLineTab = "Normal",
	BufferLineTabSelected = "Normal",
	BufferLineTabClose = "DiagnosticError",
	BufferLineCloseButton = "DiagnosticError",
	BufferLineCloseButtonVisible = "DiagnosticError",
	BufferLineCloseButtonSelected = "DiagnosticError",
	BufferLineIndicatorSelected = "PmenuSel",
	BufferLineModified = "DiagnosticWarn",
	BufferLineModifiedVisible = "DiagnosticWarn",
	BufferLineModifiedSelected = "DiagnosticWarn",
	BufferLineError = "DiagnosticError",
	BufferLineErrorVisible = "DiagnosticError",
	BufferLineErrorSelected = "DiagnosticError",
	BufferLineWarning = "DiagnosticWarn",
	BufferLineWarningVisible = "DiagnosticWarn",
	BufferLineWarningSelected = "DiagnosticWarn",
	BufferLineInfo = "DiagnosticInfo",
	BufferLineInfoVisible = "DiagnosticInfo",
	BufferLineInfoSelected = "DiagnosticInfo",
	BufferLineHint = "DiagnosticHint",
	BufferLineHintVisible = "DiagnosticHint",
	BufferLineHintSelected = "DiagnosticHint",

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
	local ok, current = pcall(vim.api.nvim_get_hl, 0, { name = group, link = true })
	return not ok or next(current) == nil
end

local bufferline_backgrounds = {
	"BufferLineFill",
	"BufferLineBackground",
	"BufferLineBuffer",
	"BufferLineBufferVisible",
	"BufferLineBufferSelected",
	"BufferLineTab",
	"BufferLineTabSelected",
}

local bufferline_separators = {
	"BufferLineSeparator",
	"BufferLineSeparatorVisible",
	"BufferLineSeparatorSelected",
}

local function make_editor_surfaces_opaque()
	-- Keep the active colorscheme's colors, but prevent terminal transparency
	-- from bleeding through the actual editor surface. Floating windows retain
	-- their own highlight groups and blend settings.
	for _, group in ipairs({ "Normal", "NormalNC" }) do
		local ok, highlight = pcall(vim.api.nvim_get_hl, 0, {
			name = group,
			link = false,
		})
		if ok and next(highlight) ~= nil then
			highlight.blend = 0
			pcall(vim.api.nvim_set_hl, 0, group, highlight)
		end
	end
end

function M.apply()
	for group, target in pairs(links) do
		if is_unset(group) then
			pcall(vim.api.nvim_set_hl, 0, group, { link = target })
		end
	end

	make_editor_surfaces_opaque()

	-- Bufferline surfaces inherit Normal. Separators are glyphs, so color both
	-- their foreground and background with Normal's background color.
	for _, group in ipairs(bufferline_backgrounds) do
		pcall(vim.api.nvim_set_hl, 0, group, { link = "Normal" })
	end
	for _, group in ipairs(bufferline_separators) do
		pcall(vim.api.nvim_set_hl, 0, group, { fg = "bg", bg = "bg" })
	end
end

function M.setup()
	local group = vim.api.nvim_create_augroup("CVIMThemeHighlights", { clear = true })

	-- Every colorscheme entry point emits ColorScheme, including :Theme and
	-- Telescope's built-in colorscheme picker.
	vim.api.nvim_create_autocmd("ColorScheme", {
		group = group,
		callback = M.apply,
	})

	-- Re-apply fallback links after lazy-loaded UI plugins initialize. Existing
	-- highlights from the colorscheme or plugin are deliberately left untouched.
	vim.api.nvim_create_autocmd("User", {
		group = group,
		pattern = { "VeryLazy", "LazyLoad" },
		callback = M.apply,
	})

	M.apply()
end

return M
