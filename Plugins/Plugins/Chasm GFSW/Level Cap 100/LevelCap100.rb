module LevelCap100
  MAX_LEVEL = 100

  BIG_REPORT_INCREASE = 10

  def self.current_cap_limit
    return MAX_LEVEL
  end
end

if Settings::MAXIMUM_LEVEL != LevelCap100::MAX_LEVEL
  Settings.send(:remove_const, :MAXIMUM_LEVEL)
  Settings.const_set(:MAXIMUM_LEVEL, LevelCap100::MAX_LEVEL)
end

module GameData
  class GrowthRate
    def self.max_level
      return LevelCap100::MAX_LEVEL
    end
  end
end

def increaseLevelCap(increase = LEVEL_CAP_INCREASE)
  return unless LEVEL_CAPS_USED
  newCap = [$game_variables[LEVEL_CAP_VAR] + increase, LevelCap100.current_cap_limit].min
  setLevelCap(newCap)
end

def levelCapMaxed?
  return $game_variables[LEVEL_CAP_VAR] >= LevelCap100.current_cap_limit
end

module LevelCap100
  HOOKS_FILE = __FILE__ unless defined?(HOOKS_FILE)

  class << self
    attr_reader :culprit
  end

  def self.ensure_max_level
    return if GameData::GrowthRate.max_level == MAX_LEVEL
    if @culprit.nil?
      loc = GameData::GrowthRate.method(:max_level).source_location
      @culprit = "max_level was #{GameData::GrowthRate.max_level}, defined at #{loc ? loc.join(':') : 'unknown'}"
      echoln("Level Cap 100: #{@culprit}; set back to #{MAX_LEVEL}") if defined?(echoln)
    end
    GameData::GrowthRate.define_singleton_method(:max_level) { LevelCap100::MAX_LEVEL }
  end

  def self.keep_level?(pkmn)
    return true if pkmn.level >= GameData::GrowthRate.max_level
    return LEVEL_CAPS_USED && pkmn.level > getLevelCap
  end

  def self.wrap?(owner, method)
    return false unless owner.method_defined?(method) || owner.private_method_defined?(method)
    loc = owner.instance_method(method).source_location
    return !(loc && loc[0] == HOOKS_FILE)
  end
end

class Pokemon
  alias levelcap100_set_exp exp= if LevelCap100.wrap?(self, :exp=)
  def exp=(value)
    LevelCap100.ensure_max_level
    levelcap100_set_exp(value)
  end
end

if defined?(PokeBattle_Battle)
  class PokeBattle_Battle
    alias levelcap100_gain_exp_one pbGainExpOne if LevelCap100.wrap?(self, :pbGainExpOne)
    def pbGainExpOne(*args)
      LevelCap100.ensure_max_level
      LevelCap100.leveling do
        pkmn = pbParty(0)[args[0]]
        next if pkmn && LevelCap100.keep_level?(pkmn)
        levelcap100_gain_exp_one(*args)
      end
    end
  end
end

if defined?(Graphics) && Graphics.respond_to?(:update)
  module Graphics
    class << self
      alias levelcap100_update update unless method_defined?(:levelcap100_update)
      def update
        LevelCap100.ensure_max_level
        levelcap100_update
      end
    end
  end
end

LevelCap100.ensure_max_level

class Options
  attr_writer :level_cap

  def level_cap
    @level_cap = 0 if @level_cap.nil?
    return @level_cap
  end
end

module LevelCap100
  def self.enforced?
    return true unless defined?($Options) && $Options.respond_to?(:level_cap)
    return $Options.level_cap == 0
  end

  def self.lift_cap?
    return @leveling && !enforced?
  end

  def self.leveling(value = true)
    old = @leveling
    @leveling = value
    return yield
  ensure
    @leveling = old
  end
end

alias levelcap100_get_level_cap getLevelCap if LevelCap100.wrap?(Object, :getLevelCap)
def getLevelCap
  return LevelCap100::MAX_LEVEL if LevelCap100.lift_cap?
  return levelcap100_get_level_cap
end

class PokeBattle_Battler
  alias levelcap100_owner_level_cap ownerLevelCap if LevelCap100.wrap?(self, :ownerLevelCap)
  def ownerLevelCap
    return LevelCap100.leveling(false) { levelcap100_owner_level_cap }
  end
end if defined?(PokeBattle_Battler)

module ItemHandlers
  class << self
    alias levelcap100_use_on_pokemon triggerUseOnPokemon if LevelCap100.wrap?(self, :triggerUseOnPokemon)
    def triggerUseOnPokemon(*args)
      return LevelCap100.leveling { levelcap100_use_on_pokemon(*args) }
    end
  end
end if defined?(ItemHandlers)

if defined?(PokemonStorageScreen)
  class PokemonStorageScreen
    [:dumpEXPDispenserMultiSelection, :dumpEXPDispenserIntoBox].each do |m|
      next unless LevelCap100.wrap?(self, m) || method_defined?("levelcap100_#{m}")
      alias_method("levelcap100_#{m}", m) if LevelCap100.wrap?(self, m)
      define_method(m) { |*args| LevelCap100.leveling { send("levelcap100_#{m}", *args) } }
    end
  end
end

if defined?(PokemonOption_Scene_Battle)
  class PokemonOption_Scene_Battle
    alias levelcap100_add_on_options pbAddOnOptions if LevelCap100.wrap?(self, :pbAddOnOptions)
    def pbAddOnOptions(options)
      options = levelcap100_add_on_options(options)
      return options unless LEVEL_CAPS_USED
      options.push(EnumOption.new(
        _INTL("Level Cap"),
        _INTL("On: Pokémon can't level up past the level cap. Off: they can, up to level {1}.", LevelCap100::MAX_LEVEL),
        [_INTL("On"), _INTL("Off")],
        proc { $Options.level_cap },
        proc { |value| $Options.level_cap = value }
      ))
      return options
    end
  end
end

if defined?(ItemHandlers)
  ItemHandlers::UseFromBag.add(:BATTLEREPORT2, proc { |item|
    if !levelCapMaxed?
      increaseLevelCap(LevelCap100::BIG_REPORT_INCREASE)
      next 3
    else
      pbMessage(_INTL("You are too skilled to learn any more from a battle report."))
      next 0
    end
  })
end
