#===============================================================================
# Text colours follow the window frame, not only the Dark Mode setting.
# Some frames (like menu frame Type 1) look the same in both modes, so with
# Dark Mode Off the Options list drew light-window colours (dark shadows) on a
# dark frame. The game's own windows already check the frame (isDarkWindowskin);
# the Options list now does too.
#===============================================================================
class Window_PokemonOption
    alias improvement_set_colors setColors if ImprovementScripts.wrap?(self, :setColors)
    def setColors
        skin = self.windowskin rescue nil
        return improvement_set_colors unless skin && !skin.disposed?
        dark = isDarkWindowskin(skin)
        @nameBaseColor   = dark ? Color.new(31 * 8, 22 * 8, 10 * 8) : Color.new(24 * 8, 15 * 8, 0)
        @nameShadowColor = dark ? PokeBattle_SceneConstants::MESSAGE_SHADOW_COLOR_DARK : Color.new(31 * 8, 22 * 8, 10 * 8)
        @selBaseColor    = dark ? Color.new(31 * 8, 17 * 8, 16 * 8) : Color.new(31 * 8, 6 * 8, 3 * 8)
        @selShadowColor  = dark ? PokeBattle_SceneConstants::MESSAGE_SHADOW_COLOR_DARK : Color.new(31 * 8, 17 * 8, 16 * 8)
    end
end if defined?(Window_PokemonOption)
