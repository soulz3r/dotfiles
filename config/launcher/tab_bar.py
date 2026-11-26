from kitty.tab_bar import draw_title


def draw_tab(draw_data, screen, tab, before, max_tab_length, index, is_last, extra_data):
    if not tab.is_active:
        return before

    draw_title(draw_data, screen, tab, index, max_tab_length)
    return screen.cursor.x
