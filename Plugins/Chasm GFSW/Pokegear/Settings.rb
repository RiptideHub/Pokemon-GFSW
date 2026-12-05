#===============================================================================
# Pokégear - settings
#
#  Opened from the pause menu's "Pokégear" tile. Six apps (Trainer Card, Quest
#  Log, Radio, Region Map, PC Box, Shop) and a Theme button. Pictures are in
#  Graphics/Pictures/Pokegear/: each "Theme N" folder has bg, icon_button
#  (normal on top, selected below), icon_theme_button, watch; app icons are
#  in the Pokegear folder itself.
#
#  APPS: [id, name, icon]. Order = order on screen (3 per row).
#  THEMES: [name, icon in Pokegear/, folder]. THEME_TEXT: text colour and its
#  shadow on each theme's clock and name bars.
#  SHOP_STOCK: [badges needed, [items]]. The shop sells every item whose
#  badge count the player has reached, in this order.
#===============================================================================
module PokegearMenu
    APPS = [
        [:card,  "Trainer Card", "icon_card"],
        [:quest, "Quest Log",    "icon_quest"],
        [:radio, "Radio",        "icon_jukebox"],
        [:map,   "Region Map",   "icon_map"],
        [:pc,    "PC Box",       "icon_pc"],
        [:shop,  "Shop",         "icon_shop"],
    ]

    THEMES = [
        ["Blue",   "icon_blue",    "Theme 1"],
        ["Pink",   "icon_magenta", "Theme 2"],
        ["Yellow", "icon_yellow",  "Theme 3"],
        ["Rocket", "icon_rocket",  "Theme 4"],
        ["Dojo",   "icon_dojo",    "Theme 5"],
        ["League", "icon_league",  "Theme 6"],
        ["Silph",  "icon_silph",   "Theme 7"],
    ]
    DEFAULT_THEME = 0

    THEME_TEXT = [
        ["F8F8F8", "282830"],
        ["F8F8F8", "602030"],
        ["F8F8F8", "605010"],
        ["F8F8F8", "282828"],
        ["483830", "D8D0C8"],
        ["F8E8A0", "401010"],
        ["F8F8F8", "105048"],
    ]

    BUTTON_POSITIONS = [[32, 92], [187, 92], [342, 92], [32, 160], [187, 160], [342, 160]]
    THEME_BUTTON     = [187, 232]
    CLOCK_POSITION   = [122, 8]
    NAME_POSITION    = [122, 330]
    FONT_SIZE        = 34

    SHOP_SPEECH = "Pokégear Shop. What would you like?"
    SHOP_STOCK = [
        [0, [:POKEBALL, :POTION]],
        [1, [:SUPERPOTION]],
        [2, [:GREATBALL]],
        [4, [:ULTRABALL, :HYPERPOTION]],
        [6, [:MAXPOTION]],
        [8, [:FULLRESTORE]],
    ]

    RADIO_TEXT = "Only static for now... The radio will be on air soon!"
end
