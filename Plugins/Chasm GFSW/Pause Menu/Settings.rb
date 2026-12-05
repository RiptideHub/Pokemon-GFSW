#===============================================================================
# Pause Menu - settings
#
# A green menu panel on the right in the spirit of the DS games: a title bar,
# then six tiles in two columns (Party, Bag, Documents, Pokégear, Options, Save),
# each a two-tone box with an icon and its label under it. The player's art
# slides in on the left over the blurred map, and a green banner at the top
# shows the player's name and money. Documents opens a list with MasterDex,
# MoveDex, Battle Guide, Level Cap, Tribes and DexNav. Pokégear opens the
# Pokégear. Options opens the options (in debug mode: a list with Debug).
#
# All positions are in game pixels (the screen is 512 x 384).
#
# Art: put any of these files in Graphics/Pictures/PauseMenu/ and they're used
# instead of the shapes drawn in code:
#   icon_party.png, icon_bag.png, icon_documents.png, icon_pokegear.png,
#   icon_options.png, icon_save.png   The tile icons (centred in the box)
#   tile.png, tile_selected.png,
#   tile_disabled.png                 One tile box (labels are drawn under it)
#   panel.png                         The whole panel, drawn at PANEL's x, y
#   banner.png                        The whole banner, drawn at 0, 0
#===============================================================================
module PauseMenu
    ENABLED = true

    #---------------------------------------------------------------------------
    # Player art
    #---------------------------------------------------------------------------
    ART = {
        :POKEMONTRAINER_Masculine   => ["Player_Masculine", 12, 63],
        :POKEMONTRAINER_Feminine    => ["Player_Feminine",  8, 79],
        :POKEMONTRAINER_Androgynous => ["Player_Feminine",  8, 79],
    }

    #---------------------------------------------------------------------------
    # Colours
    #---------------------------------------------------------------------------
    OUTLINE         = Color.new(44, 88, 64)
    DARK_GREEN      = Color.new(34, 134, 80)
    GREEN           = Color.new(28, 206, 128)
    GREEN_EDGE      = Color.new(22, 172, 106)
    TILE_TOP        = Color.new(248, 252, 250)
    TILE_BOTTOM     = Color.new(158, 220, 196)
    TILE_RIM        = Color.new(40, 112, 74)
    SELECTED        = Color.new(255, 206, 40)
    SELECTED_EDGE   = Color.new(196, 120, 0)
    DISABLED_TOP    = Color.new(206, 214, 210)
    DISABLED_BOTTOM = Color.new(156, 170, 164)
    TEXT            = Color.new(255, 255, 255)
    TEXT_SHADOW     = Color.new(44, 88, 64)
    SELECTED_TEXT   = Color.new(255, 230, 120)
    DISABLED_TEXT   = Color.new(196, 210, 204)

    #---------------------------------------------------------------------------
    # Banner
    #---------------------------------------------------------------------------
    BANNER_HEIGHT    = 40
    BANNER_STRIPE    = 4
    NAME_POSITION    = [14, 3, 260, 44]
    NAME_FONT_SIZE   = 34
    MONEY_POSITION   = [276, 3, 222, 44]
    MONEY_FONT_SIZE  = 34

    #---------------------------------------------------------------------------
    # Panel and tiles
    #---------------------------------------------------------------------------
    PANEL            = [240, 49, 266, 331]
    PANEL_BORDER     = 4
    TITLE_HEIGHT     = 32
    TITLE_TEXT       = "MENU"
    TITLE_FONT_SIZE  = 34
    TITLE_TEXT_Y     = -1

    BUTTON_WIDTH     = 80
    BUTTON_HEIGHT    = 50
    BUTTON_POSITIONS = [
        [270, 97],  [396, 97],
        [270, 191], [396, 191],
        [270, 285], [396, 285],
    ]
    TILE_RIM_WIDTH   = 3
    LABEL_HEIGHT     = 32
    LABEL_FONT_SIZE  = 26

    ICONS = {
        :POKEMON   => "icon_party",
        :BAG       => "icon_bag",
        :DOCUMENTS => "icon_documents",
        :POKEGEAR  => "icon_pokegear",
        :OPTIONS   => "icon_options",
        :SAVE      => "icon_save",
    }

    #---------------------------------------------------------------------------
    # Background
    #---------------------------------------------------------------------------
    BLUR_BACKGROUND = true
    BLUR_STRENGTH   = 2

    #---------------------------------------------------------------------------
    # Animation, in seconds
    #---------------------------------------------------------------------------
    SLIDE_TIME  = 0.10
    STAGGER     = 0.033

    #---------------------------------------------------------------------------
    # Font. nil uses the game's normal font (MessageConfig).
    #---------------------------------------------------------------------------
    FONT_NAME = nil
end
