# Modes are :NURSE, :RANGER, and :MACHINE
def momHealing(pokeBallsEventID = nil, respawn: false, pushDirection: Down, extraCharges: 0, setCenter: true)
    pokeBallsEvent = get_event(pokeBallsEventID) || nil

    stowFollowerIfActive
    pbSetPokemonCenter if setCenter && !respawn
    if respawn
        pbMessage(_INTL("First, you should restore your Pokémon to full health."))
    else
        pbMessage(_INTL("I'll take your Pokémon for a few seconds."))
    end
    $Trainer.heal_party
    if pokeBallsEvent
        setGlobalVariable(6,0)
        count = $Trainer.pokemon_count
        for i in 1..count
            pbSet(6,i)
            pbSEPlay("Battle ball shake")
            pbWait(10)
        end
        pbMoveRoute(pokeBallsEvent,
            [
                PBMoveRoute::StepAnimeOn,
            ])
    end
    if $Options.mevolume > 0
        pbMEPlay("Pkmn healing")
        pbWait(58)
    else
        pbWait(20)
    end
    if pokeBallsEvent
        setGlobalVariable(6,0)
        pbMoveRoute(pokeBallsEvent,
            [
                PBMoveRoute::StepAnimeOff,
            ])
    end
    if respawn
        pbMessage(_INTL("We hope you excel!"))
    end

    pbRespawnTrainers

    # Refill the aid kit
    if extraCharges > 0
        pbMessage(_INTL("You stuff your Aid Kit full from your large stack of supplies!"))
    end
    refillAidKit(extraCharges)

    # Starting Over to false
    setGlobalSwitch(Settings::STARTING_OVER_SWITCH,false) if respawn

    unstowFollowerIfAllowed
end