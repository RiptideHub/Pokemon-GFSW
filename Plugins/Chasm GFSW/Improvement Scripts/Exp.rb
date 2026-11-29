#===============================================================================
# Wild Pokémon give Exp, and the "Exp Share" option (whole party gets Exp).
# The battle's own Exp code is used as it is: while it hands out Exp, a wild
# battle is treated like a trainer battle (only for choosing who gets Exp; the
# trainer bonus still checks trainerBattle?), and with the option On the game's
# built-in Exp All is switched on.
#===============================================================================
class Options
    attr_writer :exp_share

    def exp_share
        @exp_share = ImprovementScripts::EXP_SHARE_DEFAULT if @exp_share.nil?
        return @exp_share
    end
end

module ImprovementScripts
    class << self
        attr_accessor :sharing_exp
    end

    def self.exp_share_on?
        return EXP_SHARE_OPTION && defined?($Options) && $Options.respond_to?(:exp_share) && $Options.exp_share == 0
    end
end

class PokeBattle_Battle
    alias improvement_gain_exp pbGainExp if ImprovementScripts.wrap?(self, :pbGainExp)
    def pbGainExp
        if ImprovementScripts::WILD_EXP && wildBattle? && !@autoTesting
            @scene.pbWildBattleSuccess if pbAllFainted?(1) && !pbAllFainted?(0)
            @improvement_wild_as_trainer = true
        end
        ImprovementScripts.sharing_exp = true
        improvement_gain_exp
    ensure
        @improvement_wild_as_trainer = false
        ImprovementScripts.sharing_exp = false
    end

    alias improvement_wild_battle wildBattle? if ImprovementScripts.wrap?(self, :wildBattle?)
    def wildBattle?
        return false if @improvement_wild_as_trainer
        return improvement_wild_battle
    end
end

module GameData
    class Item
        class << self
            alias improvement_item_exists exists? if ImprovementScripts.wrap?(self, :exists?)
            def exists?(other)
                return true if other == :EXPALL && ImprovementScripts.sharing_exp && ImprovementScripts.exp_share_on?
                return improvement_item_exists(other)
            end
        end
    end
end

class PokemonBag
    alias improvement_has_item pbHasItem? if ImprovementScripts.wrap?(self, :pbHasItem?)
    def pbHasItem?(item)
        return true if item == :EXPALL && ImprovementScripts.sharing_exp && ImprovementScripts.exp_share_on?
        return improvement_has_item(item)
    end
end

if defined?(PokemonOption_Scene_Battle)
    class PokemonOption_Scene_Battle
        alias improvement_add_on_options pbAddOnOptions if ImprovementScripts.wrap?(self, :pbAddOnOptions)
        def pbAddOnOptions(options)
            options = improvement_add_on_options(options)
            return options unless ImprovementScripts::EXP_SHARE_OPTION
            options.push(EnumOption.new(
                _INTL("Exp Share"),
                _INTL("On: every Pokémon in your party gets Exp. Points. Off: only the ones that battled."),
                [_INTL("On"), _INTL("Off")],
                proc { $Options.exp_share },
                proc { |value| $Options.exp_share = value }
            ))
            return options
        end
    end
end
