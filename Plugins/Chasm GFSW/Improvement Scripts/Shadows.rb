#===============================================================================
# Shadows: a shadow sprite under the player, NPCs and followers, drawn from
# Graphics/Pictures/Shadow.png. That picture is laid out like a character
# sheet (4 x 4 frames); the frame for the character's direction and step is
# used, anchored to the bottom centre of the frame like the character itself.
# The shadow stays on the ground while a character jumps.
# No shadow for: tile graphics, empty graphics, invisible or see-through
# characters, events named with SHADOW_EXCLUDE_EVENT_NAME, and graphics whose
# file name contains one of SHADOW_EXCLUDE_GRAPHICS.
# Options > Advanced Graphics Options > "Shadows".
#===============================================================================
class Options
    attr_writer :shadows

    def shadows
        @shadows = ImprovementScripts::SHADOWS_DEFAULT if @shadows.nil?
        return @shadows
    end
end

module ImprovementScripts
    module Shadows
        GRAPHIC = "Shadow"

        def self.enabled?
            return false unless ImprovementScripts::SHADOWS
            return true unless defined?($Options) && $Options && $Options.respond_to?(:shadows)
            return $Options.shadows == 0
        end

        def self.allowed?(character)
            return false unless character
            return false if character.respond_to?(:tile_id) && character.tile_id.to_i > 0
            name = character.respond_to?(:character_name) ? character.character_name.to_s : ""
            return false if name.empty?
            down = name.downcase
            return false if ImprovementScripts::SHADOW_EXCLUDE_GRAPHICS.any? { |g| down.include?(g.downcase) }
            if character.respond_to?(:name) && character.name.is_a?(String)
                tag = ImprovementScripts::SHADOW_EXCLUDE_EVENT_NAME
                return false if tag && !tag.empty? && character.name.downcase.include?(tag.downcase)
            end
            return true
        end

        def self.ground_y(character, sprite_y)
            if character.respond_to?(:screen_y_ground)
                return character.screen_y_ground
            end
            return sprite_y
        end
    end
end

class Sprite_Character
    alias improvement_shadow_initialize initialize if ImprovementScripts.wrap?(self, :initialize)
    def initialize(*args)
        improvement_shadow_initialize(*args)
        @improvement_shadow = Sprite.new(viewport)
        @improvement_shadow.bitmap = RPG::Cache.load_bitmap("Graphics/Pictures/", ImprovementScripts::Shadows::GRAPHIC) rescue nil
        @improvement_shadow.visible = false
        improvement_update_shadow
    end

    alias improvement_shadow_dispose dispose if ImprovementScripts.wrap?(self, :dispose)
    def dispose
        if @improvement_shadow && !@improvement_shadow.disposed?
            @improvement_shadow.bitmap.dispose if @improvement_shadow.bitmap && !@improvement_shadow.bitmap.disposed?
            @improvement_shadow.dispose
        end
        @improvement_shadow = nil
        improvement_shadow_dispose
    end

    alias improvement_shadow_update update if ImprovementScripts.wrap?(self, :update)
    def update(*args)
        result = improvement_shadow_update(*args)
        improvement_update_shadow
        return result
    end

    def improvement_update_shadow
        shadow = @improvement_shadow
        return if !shadow || shadow.disposed?
        bitmap = shadow.bitmap
        c = @character
        show = bitmap && !disposed? && visible && opacity > 0 && ImprovementScripts::Shadows.enabled? &&
               ImprovementScripts::Shadows.allowed?(c) && !(c.respond_to?(:transparent) && c.transparent)
        shadow.visible = show
        return unless show
        fw = bitmap.width / 4
        fh = bitmap.height / 4
        pattern = c.respond_to?(:pattern) ? c.pattern.to_i % 4 : 0
        row = c.respond_to?(:direction) ? ((c.direction.to_i / 2) - 1).clamp(0, 3) : 0
        shadow.src_rect.set(pattern * fw, row * fh, fw, fh)
        shadow.ox = fw / 2
        shadow.oy = fh
        shadow.x = x
        shadow.y = ImprovementScripts::Shadows.ground_y(c, y)
        shadow.z = z - 1
        shadow.zoom_x = zoom_x
        shadow.zoom_y = zoom_y
        shadow.opacity = opacity * ImprovementScripts::SHADOW_OPACITY / 255
    end
end

if defined?(PokemonOption_Scene_AdvancedGraphics)
    class PokemonOption_Scene_AdvancedGraphics
        alias improvement_shadow_add_on_options pbAddOnOptions if ImprovementScripts.wrap?(self, :pbAddOnOptions)
        def pbAddOnOptions(options)
            options = improvement_shadow_add_on_options(options)
            return options unless ImprovementScripts::SHADOWS
            options.push(EnumOption.new(
                _INTL("Shadows"),
                _INTL("Whether characters cast a shadow on the ground."),
                [_INTL("On"), _INTL("Off")],
                proc { $Options.shadows },
                proc { |value| $Options.shadows = value }
            ))
            return options
        end
    end
end
