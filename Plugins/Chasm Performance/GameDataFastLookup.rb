#===============================================================================
# GameData Fast Lookup
#-------------------------------------------------------------------------------
# GameData::Thing.get / try_get / exists? run "validate other => [...]" on every
# call. That builds a new Hash plus an Array (and an Enumerable#map) each time,
# and is the single most called method in battle: about 72,000 calls for one
# trainer AI decision, mostly GameData::BattleEffect.get from effectActive?.
#
# This adds a fast path for the common case only: the ID is already a key of
# the right kind (Symbol and/or Integer, as each module accepts) and exists in
# DATA. Then it returns exactly what the original returns: self::DATA[other].
# Every other case (String IDs, data objects, nil, wrong types, unknown IDs)
# goes to the original code, so its validation and error messages are unchanged.
# Classes that define their own self.get (Trainer, Avatar, Encounters...) are
# not affected, because their own method comes first.
#===============================================================================
module GameDataFastLookup
    module SymbolOrInteger
        def get(other)
            if other.is_a?(Symbol) || other.is_a?(Integer)
                data = self::DATA[other]
                return data unless data.nil?
            end
            super
        end

        def try_get(other)
            if other.is_a?(Symbol) || other.is_a?(Integer)
                data = self::DATA[other]
                return data unless data.nil?
            end
            super
        end

        def exists?(other)
            return true if (other.is_a?(Symbol) || other.is_a?(Integer)) && !self::DATA[other].nil?
            super
        end
    end

    module SymbolOnly
        def get(other)
            if other.is_a?(Symbol)
                data = self::DATA[other]
                return data unless data.nil?
            end
            super
        end

        def try_get(other)
            if other.is_a?(Symbol)
                data = self::DATA[other]
                return data unless data.nil?
            end
            super
        end

        def exists?(other)
            return true if other.is_a?(Symbol) && !self::DATA[other].nil?
            super
        end
    end

    module IntegerOnly
        def get(other)
            if other.is_a?(Integer)
                data = self::DATA[other]
                return data unless data.nil?
            end
            super
        end

        def try_get(other)
            if other.is_a?(Integer)
                data = self::DATA[other]
                return data unless data.nil?
            end
            super
        end

        def exists?(other)
            return true if other.is_a?(Integer) && !self::DATA[other].nil?
            super
        end
    end
end

GameData::ClassMethods.prepend(GameDataFastLookup::SymbolOrInteger)
GameData::ClassMethodsSymbols.prepend(GameDataFastLookup::SymbolOnly)
GameData::ClassMethodsIDNumbers.prepend(GameDataFastLookup::IntegerOnly)
