" ==========================================
" Wayland Clipboard Provider
" ==========================================

if has('clipboard_provider')
    let s:last_clipboard = ''
    let s:last_regtype = ''

    function! s:ClipboardAvailable() abort
        return executable('wl-copy') && executable('wl-paste')
    endfunction

    function! s:ClipboardCopy(reg, type, lines) abort
        let l:cmd = 'wl-copy'
        let l:content = join(a:lines, "\n")

        if a:reg ==# '*'
            let l:cmd .= ' -p'
        endif

        " Preserve the register type for Vim-to-Vim clipboard round trips.
        if a:type[0] ==# 'V'
            let l:content .= "\n"
        endif

        let s:last_clipboard = substitute(l:content, "\n$", "", "")
        let s:last_regtype = a:type

        silent call system(l:cmd, l:content)
    endfunction

    function! s:ClipboardPaste(reg) abort
        let l:cmd = 'wl-paste --no-newline'

        if a:reg ==# '*'
            let l:cmd .= ' -p'
        endif

        let l:content = system(l:cmd)
        let l:lines = split(l:content, "\n", 1)
        let l:type = ''

        " External applications do not provide Vim register types. Reuse the
        " original type only when the clipboard still contains our last copy.
        if l:content ==# s:last_clipboard
            let l:type = s:last_regtype
        endif

        if empty(l:lines)
            let l:lines = ['']
        endif

        return [l:type, l:lines]
    endfunction

    let v:clipproviders['wl_clipboard'] = {
        \ 'available': function('<SID>ClipboardAvailable'),
        \ 'copy': {
        \     '+': function('<SID>ClipboardCopy'),
        \     '*': function('<SID>ClipboardCopy')
        \ },
        \ 'paste': {
        \     '+': function('<SID>ClipboardPaste'),
        \     '*': function('<SID>ClipboardPaste')
        \ }
        \ }

    set clipmethod=wl_clipboard
    set clipboard=unnamedplus
endif
