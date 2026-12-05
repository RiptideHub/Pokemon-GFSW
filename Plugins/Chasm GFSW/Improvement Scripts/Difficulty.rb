#===============================================================================
# Easier battles, two switches in Options > Battle Options:
#  * "Easier Trainer AI": the opponent's AI uses EASIER_AI_PENALTIES instead of
#    Chasm's own level table (switches less, cares less about knocking out in
#    a set number of hits, about raising its stats and about Wish).
#  * "Foe Style Points": None = every Pokémon of a trainer has 0 Style
#    Points (EVs) in all stats.
# Both are read when they're needed, so a change counts from the next battle
# (Style Points) or the next move the AI picks.
#===============================================================================
class Options
    attr_writer :easier_ai, :trainer_style_points

    def easier_ai
        @easier_ai = ImprovementScripts::EASIER_AI_DEFAULT if @easier_ai.nil?
        return @easier_ai
    end

    def trainer_style_points
        @trainer_style_points = ImprovementScripts::TRAINER_STYLE_POINTS_DEFAULT if @trainer_style_points.nil?
        return @trainer_style_points
    end
end

module ImprovementScripts
    def self.easier_ai?
        return false unless EASIER_AI_OPTION
        return defined?($Options) && $Options && $Options.respond_to?(:easier_ai) && $Options.easier_ai == 0
    end

    def self.no_trainer_style_points?
        return false unless TRAINER_STYLE_POINTS_OPTION
        return defined?($Options) && $Options && $Options.respond_to?(:trainer_style_points) && $Options.trainer_style_points == 1
    end

    def self.clear_style_points(trainer)
        return unless trainer && trainer.respond_to?(:party)
        trainer.party.each do |pkmn|
            next unless pkmn
            GameData::Stat.each_main { |s| pkmn.ev[s.id] = 0 }
            pkmn.calc_stats
        end
    end
end

module GameData
    class Trainer
        alias improvement_difficulty_to_trainer to_trainer if ImprovementScripts.wrap?(self, :to_trainer)
        def to_trainer(*args)
            trainer = improvement_difficulty_to_trainer(*args)
            ImprovementScripts.clear_style_points(trainer) if ImprovementScripts.no_trainer_style_points?
            return trainer
        end
    end
end

class PokeBattle_Battler
    alias improvement_difficulty_level_nerf levelNerfIntensity if ImprovementScripts.wrap?(self, :levelNerfIntensity)
    def levelNerfIntensity(intensity = 1.0)
        return improvement_difficulty_level_nerf(intensity) unless ImprovementScripts.easier_ai?
        bracket = (level / 5.0).ceil * 5
        table = ImprovementScripts::EASIER_AI_PENALTIES
        penalty = table[bracket] || table[table.keys.max] || 0
        return penalty * intensity
    end
end

if defined?(PokemonOption_Scene_Battle)
    class PokemonOption_Scene_Battle
        alias improvement_difficulty_options pbAddOnOptions if ImprovementScripts.wrap?(self, :pbAddOnOptions)
        def pbAddOnOptions(options)
            options = improvement_difficulty_options(options)
            if ImprovementScripts::EASIER_AI_OPTION
                options.push(EnumOption.new(
                    _INTL("Easier Trainer AI"),
                    _INTL("On: opponents switch less and play less cleverly."),
                    [_INTL("On"), _INTL("Off")],
                    proc { $Options.easier_ai },
                    proc { |value| $Options.easier_ai = value }
                ))
            end
            if ImprovementScripts::TRAINER_STYLE_POINTS_OPTION
                options.push(EnumOption.new(
                    _INTL("Foe Style Points"),
                    _INTL("None: opponents' Pokémon have no Style Points."),
                    [_INTL("Normal"), _INTL("None")],
                    proc { $Options.trainer_style_points },
                    proc { |value| $Options.trainer_style_points = value }
                ))
            end
            return options
        end
    end
end
