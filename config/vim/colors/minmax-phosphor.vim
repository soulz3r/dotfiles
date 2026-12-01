" Minmax Phosphor
" Native Vim port of soulz3r/minmax.nvim.
" Palette source: config/theme/minmax-phosphor/colors.toml

hi clear
if exists("syntax_on")
  syntax reset
endif

set background=dark
let g:colors_name = "minmax-phosphor"

" Core editor surfaces
hi Normal          guifg=#9acb78 guibg=#202A21
hi NormalNC        guifg=#9acb78 guibg=#202A21
hi NormalFloat     guifg=#9acb78 guibg=#202A21
hi SignColumn      guifg=#9acb78 guibg=#202A21
hi FoldColumn      guifg=#58734a guibg=#202A21
hi Folded          guifg=#58734a guibg=#202A21 gui=italic
hi EndOfBuffer     guifg=#344b32
hi NonText         guifg=#344b32
hi Whitespace      guifg=#344b32
hi SpecialKey      guifg=#58734a
hi LineNr          guifg=#58734a
hi CursorLineNr    guifg=#c4e6a0 gui=bold
hi Cursor          guifg=#090d08 guibg=#c4e6a0
hi lCursor         guifg=#090d08 guibg=#c4e6a0
hi CursorLine      guibg=NONE
hi ColorColumn     guibg=NONE
hi WinSeparator    guifg=#344b32 guibg=NONE
hi VertSplit       guifg=#344b32 guibg=NONE

" Selection, search, and matching
hi Visual          guifg=#c4e6a0 guibg=NONE gui=reverse
hi VisualNOS       guifg=#c4e6a0 guibg=NONE gui=reverse
hi Search          guifg=#efc477 guibg=NONE gui=underline
hi IncSearch       guifg=#090d08 guibg=#efc477 gui=bold
hi CurSearch       guifg=#090d08 guibg=#efc477 gui=bold
hi MatchParen      guifg=#c4e6a0 guibg=NONE gui=bold,underline
hi Substitute      guifg=#090d08 guibg=#efc477

" Floating windows and completion
hi FloatBorder     guifg=#79a85b guibg=#202A21
hi FloatTitle      guifg=#d6a45d guibg=#202A21 gui=bold
hi FloatFooter     guifg=#58734a guibg=#202A21
hi Pmenu           guifg=#9acb78 guibg=#202A21
hi PmenuSel        guifg=#c4e6a0 guibg=NONE gui=reverse,bold
hi PmenuSbar       guibg=#202A21
hi PmenuThumb      guibg=#58734a
hi WildMenu        guifg=#090d08 guibg=#c4e6a0 gui=bold
hi Question        guifg=#d6a45d gui=bold
hi MoreMsg         guifg=#79a85b gui=bold
hi ModeMsg         guifg=#c4e6a0 gui=bold
hi MsgArea         guifg=#9acb78
hi MsgSeparator    guifg=#344b32
hi Title           guifg=#c4e6a0 gui=bold
hi Directory       guifg=#c4e6a0 gui=bold

" Syntax
hi Comment         guifg=#58734a gui=italic
hi Constant        guifg=#d6a45d
hi String          guifg=#b6bd78
hi Character       guifg=#b6bd78
hi Number          guifg=#d6a45d
hi Boolean         guifg=#efc477 gui=bold
hi Float           guifg=#d6a45d
hi Identifier      guifg=#9acb78
hi Function        guifg=#c4e6a0 gui=bold
hi Statement       guifg=#9acb78 gui=bold
hi Conditional     guifg=#9acb78 gui=bold
hi Repeat          guifg=#9acb78 gui=bold
hi Label           guifg=#79a85b gui=bold
hi Operator        guifg=#d6a45d
hi Keyword         guifg=#9acb78 gui=bold
hi Exception       guifg=#9acb78 gui=bold
hi Type            guifg=#79a85b gui=bold
hi StorageClass    guifg=#9acb78 gui=bold
hi Structure       guifg=#79a85b gui=bold
hi Typedef         guifg=#79a85b gui=bold
hi PreProc         guifg=#79a85b gui=bold
hi Include         guifg=#d6a45d gui=bold
hi Define          guifg=#79a85b gui=bold
hi Macro           guifg=#d6a45d gui=bold
hi PreCondit       guifg=#79a85b gui=bold
hi Special         guifg=#d6a45d
hi SpecialChar     guifg=#efc477
hi Tag             guifg=#79a85b gui=bold
hi Delimiter       guifg=#79a85b
hi Underlined      guifg=#c4e6a0 gui=underline
hi Todo            guifg=#090d08 guibg=#efc477 gui=bold
hi Error           guifg=#d97968 gui=bold
hi ErrorMsg        guifg=#d97968 gui=bold
hi WarningMsg      guifg=#d6a45d gui=bold

" Diff and diagnostics
hi DiffAdd         guifg=#9acb78 guibg=NONE
hi DiffChange      guifg=#d6a45d guibg=NONE
hi DiffDelete      guifg=#d97968 guibg=NONE
hi DiffText        guifg=#efc477 guibg=NONE gui=underline
hi DiagnosticError guifg=#d97968
hi DiagnosticWarn  guifg=#d6a45d
hi DiagnosticInfo  guifg=#79a85b
hi DiagnosticHint  guifg=#58734a

" Status and tab lines
hi StatusLine      guifg=#9acb78 guibg=NONE
hi StatusLineNC    guifg=#58734a guibg=NONE
hi TabLine         guifg=#58734a guibg=NONE
hi TabLineFill     guibg=NONE
hi TabLineSel      guifg=#c4e6a0 guibg=NONE gui=bold,underline
hi User1           guifg=#090d08 guibg=#79a85b gui=bold
hi User2           guifg=#090d08 guibg=#c4e6a0 gui=bold

" C and C++ syntax groups, matching the Neovim Minmax port.
hi cStatement      guifg=#9acb78 gui=bold
hi cType           guifg=#79a85b gui=bold
hi cStorageClass   guifg=#9acb78 gui=bold
hi cStructure      guifg=#79a85b gui=bold
hi cOperator       guifg=#d6a45d
hi cConstant       guifg=#d6a45d
hi cPreProc        guifg=#79a85b gui=bold
hi cInclude        guifg=#d6a45d gui=bold
hi cDefine         guifg=#d6a45d gui=bold
hi cppStatement    guifg=#9acb78 gui=bold
hi cppType         guifg=#79a85b gui=bold
hi cppAccess       guifg=#9acb78 gui=bold
hi cppModifier     guifg=#9acb78 gui=bold

" Netrw and common built-in interfaces
hi netrwDir        guifg=#c4e6a0 gui=bold
hi netrwClassify   guifg=#79a85b
hi netrwLink       guifg=#b6bd78
hi netrwExe        guifg=#79a85b gui=bold
hi netrwSymLink    guifg=#58734a gui=italic
hi netrwTreeBar    guifg=#344b32
hi helpLeadBlank   guifg=#58734a
hi helpNormal      guifg=#9acb78
