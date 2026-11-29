#===============================================================================
# Improvement Scripts - settings
#
#  * Gold text: highlighted words in messages (\c[1] in RPG Maker text) and the
#    speaker's name above the text box (setSpeaker) are gold instead of blue.
#  * Wild Pokémon give Exp, like trainers' Pokémon (without the trainer bonus).
#  * Options > Battle Options > "Exp Share": On = every Pokémon in the party
#    gets Exp from each battle, not only the ones that fought.
#  * MasterDex: no search (Action key, hint and stored searches).
#  * Dark Mode Off: the Options list's colours follow the window frame (some
#    frames look the same in both modes).
#  * Starter portrait: starterPortrait(:SPECIES) / hideStarterPortrait in an
#    event's Script command shows a small box with the Pokémon's icon.
# The gold bag pocket icons are pictures: Graphics/Pictures/Bag/icon_pocket*.png
#===============================================================================
module ImprovementScripts
    # Gold for highlighted text: text colour, shadow colour (RRGGBB).
    # On dark text boxes the two are swapped, like every other text colour.
    GOLD_TEXT   = "C88A00"
    GOLD_SHADOW = "F0D070"

    # Speaker names above the text box in gold
    GOLD_SPEAKER_NAMES = true

    # Wild Pokémon give Exp
    WILD_EXP = true

    # Show the "Exp Share" option, and what it starts as (0 = On, 1 = Off)
    EXP_SHARE_OPTION  = true
    EXP_SHARE_DEFAULT = 1

    # MasterDex without its search function
    NO_DEX_SEARCH = true

    # Starter portrait box: size, and position (nil = right side, just above
    # the text box)
    PORTRAIT_SIZE = 88
    PORTRAIT_X    = nil
    PORTRAIT_Y    = nil
end
