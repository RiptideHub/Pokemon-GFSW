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
#  * Starter portrait: starterPortrait(:SPECIES) / hideStarterPortrait in an
#    event's Script command shows a small box with the Pokémon's icon.
# The gold bag pocket icons are pictures: Graphics/Pictures/Bag/icon_pocket*.png
#===============================================================================
module ImprovementScripts
    GOLD_TEXT   = "C88A00"
    GOLD_SHADOW = "F0D070"

    GOLD_SPEAKER_NAMES = true

    WILD_EXP = true

    EXP_SHARE_OPTION  = true
    EXP_SHARE_DEFAULT = 1

    PORTRAIT_SIZE = 88
    PORTRAIT_X    = nil
    PORTRAIT_Y    = nil
end
