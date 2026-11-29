#===============================================================================
# Gold text: colour 1 (\c[1], "blue") and speaker names
#===============================================================================
module ImprovementScripts
    # [text, shadow] for gold, swapped on dark text boxes
    def self.gold_pair(dark)
        return dark ? [GOLD_SHADOW, GOLD_TEXT] : [GOLD_TEXT, GOLD_SHADOW]
    end

    def self.gold_tag(dark = (defined?(darkMode?) && darkMode?))
        base, shadow = gold_pair(dark)
        return "<c3=#{base},#{shadow}>"
    end
end

alias improvement_text_colors getTextColorsFromIDNumber if ImprovementScripts.wrap?(Object, :getTextColorsFromIDNumber)
def getTextColorsFromIDNumber(colorID, isDarkSkin: darkMode?, asTag: false)
    return improvement_text_colors(colorID, isDarkSkin: isDarkSkin, asTag: asTag) if colorID != 1
    base, shadow = ImprovementScripts.gold_pair(isDarkSkin)
    return asTag ? format("<c3=%s,%s>", base, shadow) : [base, shadow]
end

alias improvement_set_speaker setSpeaker if ImprovementScripts.wrap?(Object, :setSpeaker)
def setSpeaker(speakerName, viewport = nil)
    improvement_set_speaker(speakerName, viewport)
    return unless ImprovementScripts::GOLD_SPEAKER_NAMES && speakerName.is_a?(String) && !speakerName.start_with?("<c3=")
    window = $SpeakerNameWindow
    return unless window
    dark = (defined?(isDarkWindowskin) && window.respond_to?(:windowskin)) ? isDarkWindowskin(window.windowskin) : darkMode?
    window.text = ImprovementScripts.gold_tag(dark) + window.text
    refreshSpeakerWindow if defined?(refreshSpeakerWindow)
end
