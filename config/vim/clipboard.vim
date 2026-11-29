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

        " Preserve Vim's register type when the same clipboard is pasted
        " back into Vim. Linewise registers need their terminating newline.
        if a:type[0] ==# 'V'
            let l:content .= "\n"
        endif

        let s:last_clipboard = l:content
        let s:last_regtype = a:type

        silent call system(l:cmd, l:content)
    endfunction

    function! s:ClipboardPaste(reg) abort
        let l:cmd = 'wl-paste'

        if a:reg ==# '*'
            let l:cmd .= ' -p'
        endif

        let l:content = system(l:cmd)

        " Keep the original register type for content copied by this provider.
        if l:content ==# s:last_clipboard && !empty(s:last_regtype)
            let l:type = s:last_regtype
        elseif l:content =~# "\n$"
            " External clipboard text ending in a newline is treated as
            " linewise; other external text is treated as characterwise.
            let l:type = 'V'
            let l:content = strpart(l:content, 0, strlen(l:content) - 1)
        else
            let l:type = 'v'
        endif

        let l:lines = split(l:content, "\n", 1)

        if empty(l:lines)
            let l:lines = ['']
        endif

        " A trailing empty split item represents the linewise terminator,
        " not an additional empty line in the register.
        if l:type ==# 'V' && len(l:lines) > 1 && empty(l:lines[-1])
            call remove(l:lines, -1)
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
