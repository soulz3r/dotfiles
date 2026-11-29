" ==========================================
" Wayland Clipboard Provider
" ==========================================

if has('clipboard_provider')
    function! s:ClipboardAvailable() abort
        return executable('wl-copy') && executable('wl-paste')
    endfunction

    function! s:ClipboardCopy(reg, type, lines) abort
        let l:cmd = 'wl-copy'

        if a:reg ==# '*'
            let l:cmd .= ' -p'
        endif

        silent call system(l:cmd, a:lines)
    endfunction

    function! s:ClipboardPaste(reg) abort
        let l:cmd = 'wl-paste --no-newline'

        if a:reg ==# '*'
            let l:cmd .= ' -p'
        endif

        return ['', systemlist(l:cmd)]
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
