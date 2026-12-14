#===============================================================================
# Improvement Scripts - settings
#
#  * Gold text: highlighted words in messages (\c[1] in RPG Maker text) and the
#    speaker's name above the text box (setSpeaker) are gold instead of blue.
#  * Wild Pokémon give Exp, like trainers' Pokémon (without the trainer bonus).
#  * Options > Battle Options > "Exp Share": On = every Pokémon in the party
#    gets Exp from each battle, not only the ones that fought.
#  * Dark Mode Off: the Options list's colours follow the window frame (some
#    frames look the same in both modes).
#  * MasterDex Area page: no hidden maps (Tectonic's visited switches unused).
#  * Seamless day and night: the outdoor tint changes every frame, with an
#    orange sunrise and sunset (HOURLY_TONES).
#  * Sun rays: soft light beams on outdoor maps that follow the sun (from the
#    top-left in the morning to the top-right at sunset), orange at dawn and
#    dusk and gone at night. Options > Advanced Graphics Options > "Sun Rays".
#    The beams are a picture: Graphics/Pictures/SunRays.png
#  * Options > Battle Options > "Easier Trainer AI" and "Foe Style
#    Points" (None = trainers' Pokémon have 0 Style Points).
#  * Shadows under the player, NPCs and followers (Graphics/Pictures/Shadow.png).
#    Options > Advanced Graphics Options > "Shadows".
#  * Starter portrait: starterPortrait(:SPECIES) / hideStarterPortrait in an
#    event's Script command shows a small box with the Pokémon's icon.
# The gold bag pocket icons are pictures: Graphics/Pictures/Bag/icon_pocket*.png
#===============================================================================
module ImprovementScripts
    GOLD_TEXT   = "C88A00"
    GOLD_SHADOW = "F0D070"

    GOLD_SPEAKER_NAMES = true

    WILD_EXP = true

    SEAMLESS_DAY_NIGHT = true

    #---------------------------------------------------------------------------
    # Day and night colours: hour => [red, green, blue, grey]. These replace
    # those hours in PBDayNight::HourlyTones (Chasm Other); other hours keep
    # Chasm's colours. More red and less blue = more orange; grey washes the
    # colours out. Remove a line to use Chasm's colour for that hour again.
    #---------------------------------------------------------------------------
    HOURLY_TONES = {
        6  => [20, -15, -50, 10],
        7  => [15,  -5, -35,  0],
        8  => [ 5,   0, -15,  0],
        17 => [ 5,  -5, -15,  0],
        18 => [30, -15, -55,  0],
        19 => [10, -40, -40, 10],
    }

    SUN_RAYS         = true
    SUN_RAYS_DEFAULT = 0

    #---------------------------------------------------------------------------
    # Sun rays: hour => [red, green, blue, strength 0-100]. Hours between two
    # lines blend smoothly; before the first and after the last there is none.
    # SUN_RAYS_PATH: hour the sun starts on the left and hour it ends on the
    # right. SUN_RAYS_NOON_GAP: hours before and after noon over which the rays
    # fade out and back in while the sun switches sides. SUN_RAYS_WEATHER: how
    # strong the rays are in each weather (any weather not listed hides them).
    #---------------------------------------------------------------------------
    SUN_RAYS_COLORS = {
        5  => [255, 150,  90,  0],
        6  => [255, 160,  80, 75],
        7  => [255, 195, 120, 60],
        8  => [255, 225, 160, 45],
        10 => [255, 245, 215, 30],
        15 => [255, 240, 200, 30],
        16 => [255, 215, 150, 45],
        17 => [255, 170,  90, 65],
        18 => [255, 140,  70, 75],
        19 => [240, 110,  90, 35],
        20 => [200, 100, 120,  0],
    }
    SUN_RAYS_PATH    = [6, 19]
    SUN_RAYS_NOON_GAP = 1.5
    SUN_RAYS_WEATHER = { :None => 1.4, :Overcast => 1.4, :Sun => 1.7, :Windy => 1.3, :StrongWinds => 1.3, :Dusty => 0.6 , :GreenLeaves => 1.2, :Rain => 0.6}

    EASIER_AI_OPTION            = true
    EASIER_AI_DEFAULT           = 1
    TRAINER_STYLE_POINTS_OPTION = true
    TRAINER_STYLE_POINTS_DEFAULT = 0

    #---------------------------------------------------------------------------
    # Easier Trainer AI: level => how much the AI is held back (Chasm's own
    # table goes 15 at level 5 down to 0 from level 35). Levels above the last
    # line use the last line.
    #---------------------------------------------------------------------------
    EASIER_AI_PENALTIES = {
        5 => 30, 10 => 30, 15 => 30, 20 => 28, 25 => 26, 30 => 24, 35 => 22,
        40 => 20, 45 => 18, 50 => 16, 55 => 14, 60 => 14, 65 => 14, 70 => 14,
    }

    SHADOWS         = true
    SHADOWS_DEFAULT = 0
    SHADOW_OPACITY  = 255
    SHADOW_EXCLUDE_EVENT_NAME = "noshadow"
    SHADOW_EXCLUDE_GRAPHICS   = ["door"]

    EXP_SHARE_OPTION  = true
    EXP_SHARE_DEFAULT = 1

    PORTRAIT_SIZE = 88
    PORTRAIT_X    = nil
    PORTRAIT_Y    = nil
end
