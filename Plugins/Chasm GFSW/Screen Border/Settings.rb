#===============================================================================
# Screen Border - settings
#
#  The game stays 512 x 384 in the middle of a 16:9 screen; the strips on both
#  sides show border art. Options > Advanced Graphics Options > "Screen Border"
#  picks one of BORDERS.
#
#  BORDERS: [name shown in Options, picture in Graphics/Pictures/Borders/].
#  A picture is the whole screen (682 x 384 with WIDTH 85); only the side
#  strips show, so its middle can be anything. nil = plain black.
#  WIDTH: width of each side strip in pixels (85 = 16:9).
#===============================================================================
module ScreenBorder
    ENABLED = true
    WIDTH   = 85

    BORDERS = [
        ["Holaria", "Holaria"],
        ["Black",   nil],
    ]
    DEFAULT = 0
end
