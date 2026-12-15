" MinMax Phosphor
" Native Vim port of soulz3r/minmax.nvim.
" Palette source: lua/minmax/theme.lua (phosphor variant).

hi clear
if exists("syntax_on")
  syntax reset
endif

set background=dark
let g:colors_name = "minmax-phosphor"

" Core editor surfaces
hi Normal          guifg=#C6CAD8 guibg=#151822
hi NormalNC        guifg=#C6CAD8 guibg=#151822
hi NormalFloat     guifg=#C6CAD8 guibg=#151822
hi SignColumn      guifg=#C6CAD8 guibg=#151822
hi FoldColumn      guifg=#777D99 guibg=#151822
hi Folded          guifg=#777D99 guibg=#1B1F2A gui=italic
hi EndOfBuffer     guifg=#536B5B
hi NonText         guifg=#536B5B
hi Whitespace      guifg=#536B5B
hi SpecialKey      guifg=#777D99
hi LineNr          guifg=#62677F
hi CursorLineNr    guifg=#D7E9C3 gui=bold
hi Cursor          guifg=#151822 guibg=#D7E9C3
hi lCursor         guifg=#151822 guibg=#D7E9C3
hi CursorLine      guibg=NONE
hi ColorColumn     guibg=NONE
hi WinSeparator    guifg=#414458 guibg=NONE
hi VertSplit       guifg=#414458 guibg=NONE

" Selection, search, and matching
hi Visual          guifg=#D7E9C3 guibg=#3A4057
hi VisualNOS       guifg=#D7E9C3 guibg=#3A4057
hi Search          guifg=#F2AD72 guibg=NONE gui=underline
hi IncSearch       guifg=#151822 guibg=#E8D58E gui=bold
hi CurSearch       guifg=#151822 guibg=#E8D58E gui=bold
hi MatchParen      guifg=#D7E9C3 guibg=NONE gui=bold,underline
hi Substitute      guifg=#151822 guibg=#E8D58E

" Floating windows and completion
hi FloatBorder     guifg=#414458 guibg=#151822
hi FloatTitle      guifg=#F2AD72 guibg=#151822 gui=bold
hi FloatFooter     guifg=#777D99 guibg=#151822
hi Pmenu           guifg=#C6CAD8 guibg=#151822
hi PmenuSel        guifg=#D7E9C3 guibg=#3A4057 gui=bold
hi PmenuSbar       guibg=#1B1F2A
hi PmenuThumb      guibg=#414458
hi WildMenu        guifg=#151822 guibg=#D7E9C3 gui=bold
hi Question        guifg=#F2AD72 gui=bold
hi MoreMsg         guifg=#91DF79 gui=bold
hi ModeMsg         guifg=#D7E9C3 gui=bold
hi MsgArea         guifg=#C6CAD8
hi MsgSeparator    guifg=#414458
hi Title           guifg=#D7E9C3 gui=bold
hi Directory       guifg=#D7E9C3 gui=bold

" Syntax
hi Comment         guifg=#62677F gui=italic
hi Constant        guifg=#F2AD72
hi String          guifg=#E8D58E
hi Character       guifg=#E8D58E
hi Number          guifg=#E8D58E
hi Boolean         guifg=#E8D58E gui=bold
hi Float           guifg=#E8D58E
hi Identifier      guifg=#B8E49B
hi Function        guifg=#D7E9C3 gui=bold
hi Statement       guifg=#B8E49B gui=bold
hi Conditional     guifg=#B8E49B gui=bold
hi Repeat          guifg=#B8E49B gui=bold
hi Label           guifg=#83D9D0 gui=bold
hi Operator        guifg=#F2AD72
hi Keyword         guifg=#B8E49B gui=bold
hi Exception       guifg=#E58D91 gui=bold
hi Type            guifg=#83D9D0 gui=bold
hi StorageClass    guifg=#B8E49B gui=bold
hi Structure       guifg=#83D9D0 gui=bold
hi Typedef         guifg=#83D9D0 gui=bold
hi PreProc         guifg=#83D9D0 gui=bold
hi Include         guifg=#F2AD72 gui=bold
hi Define          guifg=#83D9D0 gui=bold
hi Macro           guifg=#F2AD72 gui=bold
hi PreCondit       guifg=#83D9D0 gui=bold
hi Special         guifg=#F2AD72
hi SpecialChar     guifg=#E8D58E
hi Tag             guifg=#83D9D0 gui=bold
hi Delimiter       guifg=#8DBCF0
hi Underlined      guifg=#D7E9C3 gui=underline
hi Todo            guifg=#151822 guibg=#F2AD72 gui=bold
hi Error           guifg=#E58D91 gui=bold
hi ErrorMsg        guifg=#E58D91 gui=bold
hi WarningMsg      guifg=#F2AD72 gui=bold

" Diff and diagnostics
hi DiffAdd         guifg=#91DF79 guibg=NONE
hi DiffChange      guifg=#F2AD72 guibg=NONE
hi DiffDelete      guifg=#E58D91 guibg=NONE
hi DiffText        guifg=#E8D58E guibg=NONE gui=underline
hi DiagnosticError guifg=#E58D91
hi DiagnosticWarn  guifg=#F2AD72
hi DiagnosticInfo  guifg=#83D9D0
hi DiagnosticHint  guifg=#777D99

" Status and tab lines
hi StatusLine      guifg=#C6CAD8 guibg=#1B1F2A
hi StatusLineNC    guifg=#777D99 guibg=#151822
hi TabLine         guifg=#777D99 guibg=#151822
hi TabLineFill     guibg=#151822
hi TabLineSel      guifg=#D7E9C3 guibg=#22283A gui=bold
hi User1           guifg=#151822 guibg=#91DF79 gui=bold
hi User2           guifg=#151822 guibg=#D7E9C3 gui=bold

" C and C++ syntax groups, matching the Neovim MinMax port.
hi cStatement      guifg=#B8E49B gui=bold
hi cType           guifg=#83D9D0 gui=bold
hi cStorageClass   guifg=#B8E49B gui=bold
hi cStructure      guifg=#83D9D0 gui=bold
hi cOperator       guifg=#F2AD72
hi cConstant       guifg=#E8D58E
hi cPreProc        guifg=#83D9D0 gui=bold
hi cInclude        guifg=#F2AD72 gui=bold
hi cDefine         guifg=#F2AD72 gui=bold
hi cppStatement    guifg=#B8E49B gui=bold
hi cppType         guifg=#83D9D0 gui=bold
hi cppAccess       guifg=#B8E49B gui=bold
hi cppModifier     guifg=#B8E49B gui=bold

" Netrw and common built-in interfaces
hi netrwDir        guifg=#D7E9C3 gui=bold
hi netrwClassify   guifg=#91DF79
hi netrwLink       guifg=#E8D58E
hi netrwExe        guifg=#91DF79 gui=bold
hi netrwSymLink    guifg=#777D99 gui=italic
hi netrwTreeBar    guifg=#536B5B
hi helpLeadBlank   guifg=#777D99
hi helpNormal      guifg=#C6CAD8
