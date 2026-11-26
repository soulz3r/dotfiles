from kitty.tab_bar import draw_title

TAB_ICONS = {
    "Launcher": "󰀻",
    "Yazi": "󰉋",
}


def draw_tab(draw_data, screen, tab, before, max_tab_length, index, is_last, extra_data):
    if not tab.is_active:
        return before

    icon = TAB_ICONS.get(tab.title, "󰆍")
    screen.draw(f"{icon}  ")
    draw_title(draw_data, screen, tab, index, max(1, max_tab_length - 6))
    screen.draw("  ●")
    return screen.cursor.x
