#===============================================================================
# MasterDex without its search: the Action key does nothing on the list, the
# "ACTION/Z to search" hint is gone, and a search kept in an older save is
# dropped so the full list always shows.
# Prepended (not aliased) because Tribes Switch prepends to the same class: an
# alias made after a prepend on the same method would call itself forever.
#===============================================================================
module ImprovementScripts
    module DexHook
        def pbStartScene(*args)
            $PokemonGlobal.stored_search = nil if ImprovementScripts::NO_DEX_SEARCH && $PokemonGlobal
            return super
        end

        def pbDexSearch
            return super unless ImprovementScripts::NO_DEX_SEARCH
        end

        def pbDrawTextPositions(bitmap, textpos)
            if ImprovementScripts::NO_DEX_SEARCH
                hints = [_INTL("ACTION/Z to search."), _INTL("ACTION/Z to search further.")]
                textpos = textpos.reject { |entry| hints.include?(entry[0]) }
            end
            return super(bitmap, textpos)
        end
    end
end

PokemonPokedex_Scene.prepend(ImprovementScripts::DexHook) if defined?(PokemonPokedex_Scene)
