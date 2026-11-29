#===============================================================================
# Tiny starter portrait: the Pokémon's animated icon in a small framed box above
# the text box, while the player looks at a starter's ball.
#
# In the ball's event (RPG Maker XP), add a Script command:
#     starterPortrait(:TOTODILE)
# before the "Inside is ..." text, and
#     hideStarterPortrait
# where it should go away (it also goes away by itself when the event ends).
#===============================================================================
module ImprovementScripts
    module StarterPortrait
        class << self
            attr_reader :window, :icon
        end

        def self.show(species, shiny = false)
            hide
            size = ImprovementScripts::PORTRAIT_SIZE
            @window = Window_AdvancedTextPokemon.new("")
            @window.setSkin(MessageConfig.pbGetSpeechFrame)
            @window.width  = size
            @window.height = size
            @window.x = ImprovementScripts::PORTRAIT_X || Graphics.width - size - 4
            @window.y = ImprovementScripts::PORTRAIT_Y || Graphics.height - 96 - size
            @window.z = 99_998
            @icon = PokemonSpeciesIconSprite.new(species)
            @icon.shiny = shiny
            @icon.setOffset(PictureOrigin::Center)
            @icon.x = @window.x + size / 2
            @icon.y = @window.y + size / 2
            @icon.z = @window.z + 1
        end

        def self.hide
            @icon.dispose if @icon && !@icon.disposed?
            @window.dispose if @window && !@window.disposed?
            @icon = nil
            @window = nil
        end

        def self.showing?
            return @window && !@window.disposed?
        end

        def self.update
            return unless showing?
            if !defined?(pbMapInterpreterRunning?) || !pbMapInterpreterRunning?
                hide
                return
            end
            @icon.update
        end
    end
end

def starterPortrait(species, shiny = false)
    ImprovementScripts::StarterPortrait.show(species, shiny)
    return true
end

def hideStarterPortrait
    ImprovementScripts::StarterPortrait.hide
    return true
end

module Graphics
    class << self
        alias improvement_update update unless method_defined?(:improvement_update)
        def update
            improvement_update
            ImprovementScripts::StarterPortrait.update
        end
    end
end
