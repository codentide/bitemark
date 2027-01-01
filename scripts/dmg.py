# The settings of dmgbuild for scripts/dmg.sh. The sizes go with brand/dmg/background.html: another icon
# or text size takes the names out of their red labels.
root = defines["root"]  # noqa: F821, dmgbuild gives it

files = [f"{root}/build/Bitemark.app"]
symlinks = {"Applications": "/Applications"}
# No hide_extensions: it marks the app with Finder information, and its signature is no longer valid.

# The one of twice the pixels, next to it, is taken too.
background = f"{root}/brand/dmg/background.png"
# The height counts the title bar: 28 points more than the image.
window_rect = ((200, 200), (660, 428))
default_view = "icon-view"
show_toolbar = False
show_sidebar = False
show_status_bar = False
show_pathbar = False
show_tab_view = False

icon_size = 128
text_size = 13
icon_locations = {"Bitemark.app": (170, 190), "Applications": (490, 190)}
