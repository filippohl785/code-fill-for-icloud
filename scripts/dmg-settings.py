# dmgbuild settings for the installer disk image: the app on the left, an
# arrow (in the background image), and a link to Applications on the right.
# Used by scripts/make-dmg.sh; values come in through -D app=… etc.
import os

app = defines["app"]  # noqa: F821  (provided by dmgbuild)
app_name = os.path.basename(app)

format = "ULFO"                     # LZFSE compressed, read-only
filesystem = "APFS"
files = [app]
symlinks = {"Applications": "/Applications"}
icon = defines["icon"]              # noqa: F821  volume icon
background = defines["background"]  # noqa: F821  1x + 2x TIFF, 660x400 pt

window_rect = ((200, 140), (660, 400))
default_view = "icon-view"
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
show_icon_preview = False
include_icon_view_settings = True
include_list_view_settings = False
arrange_by = None
icon_size = 128
text_size = 13
icon_locations = {app_name: (165, 190), "Applications": (495, 190)}
hide_extension = [app_name]
