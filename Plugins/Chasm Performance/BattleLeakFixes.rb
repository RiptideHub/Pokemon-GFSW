#===============================================================================
# Battle Leak Fixes
#-------------------------------------------------------------------------------
# In mkxp-z a Bitmap that is never disposed is never freed, even after Ruby
# garbage-collects it. Five places in Tectonic 3.4.2 drop images without
# disposing them; all of them run on every battle (the map scene is rebuilt
# afterwards), so memory grows for as long as the game stays open.
#===============================================================================

#-------------------------------------------------------------------------------
# 0. RPG::Cache.clear orphaned every cached image (the main leak).
#    mkxp-z's built-in clear is just "@cache = {}". Tectonic calls it at the
#    start of every battle (pbSceneStandby) and in Scene_Map#recreateSpritesets.
#    Dropping an entry frees nothing: whoever still uses that image keeps it,
#    and images retained for the whole game (windowskins via RPG::Cache.retain)
#    or with a leftover reference are never disposed by anyone. After the clear
#    they are loaded again as new copies, so one more copy leaks every battle.
#    Keeping the entries that are still alive frees exactly the same memory as
#    before (none) but lets them be reused instead of duplicated.
#-------------------------------------------------------------------------------
module CacheClearLeakFix
    def clear
        alive = {}
        (@cache || {}).each { |key, bitmap| alive[key] = bitmap if bitmap && !bitmap.disposed? }
        super
        @cache.merge!(alive)
    end
end
RPG::Cache.singleton_class.prepend(CacheClearLeakFix)

#-------------------------------------------------------------------------------
# 1. Weather particle images were never disposed.
#    OverworldWeather#disposeBitmaps checks "@particleBitmap" (singular, never
#    set) instead of "@particleBitmaps", so the dispose line never runs.
#-------------------------------------------------------------------------------
module WeatherParticleLeakFix
    def prepare_bitmaps(type, resetParticles = true, resetTiles = true)
        old = (resetParticles && @particleBitmaps) ? @particleBitmaps : nil
        super
        old.each { |bitmap| bitmap.dispose if bitmap && !bitmap.disposed? } if old
    end

    def dispose
        particles = @particleBitmaps
        super
        particles.each { |bitmap| bitmap.dispose if bitmap && !bitmap.disposed? } if particles
        @particleBitmaps = nil
    end
end
OverworldWeather.prepend(WeatherParticleLeakFix)

#-------------------------------------------------------------------------------
# 2. Waypoint totems never disposed their activation animation (about 1.1 MB).
#    LightEffect_Totem creates @activationSprite, but uses LightEffect#dispose,
#    which only disposes @light.
#-------------------------------------------------------------------------------
module TotemLightLeakFix
    def dispose
        @activationSprite.dispose if @activationSprite && !@activationSprite.disposed?
        @activationSprite = nil
        super
    end
end
LightEffect_Totem.prepend(TotemLightLeakFix)

#-------------------------------------------------------------------------------
# 3. The battle command menu loads its cursor image twice (two identical lines
#    in CommandMenuDisplay#initialize); the first copy is overwritten and never
#    released (about 0.7 MB per battle).
#-------------------------------------------------------------------------------
module CommandMenuCursorLeakFix
    def initialize(*args)
        $battleLeakFixCreated = []
        begin
            super
        ensure
            created = $battleLeakFixCreated || []
            $battleLeakFixCreated = nil
            created.each do |bitmap, file|
                next unless file.to_s.include?("cursor_command")
                next if bitmap.equal?(@buttonBitmap)
                bitmap.dispose
            end
        end
    end
end
CommandMenuDisplay.prepend(CommandMenuCursorLeakFix)

module AnimatedBitmapCreationLog
    def initialize(file, *args)
        super
        $battleLeakFixCreated << [self, file] if $battleLeakFixCreated
    end
end
AnimatedBitmap.prepend(AnimatedBitmapCreationLog)

#-------------------------------------------------------------------------------
# 4. The fight menu disposes six of its seven images but not the cursor shade.
#-------------------------------------------------------------------------------
module FightMenuShadeLeakFix
    def dispose
        super
        @cursorShadeBitmap.dispose if @cursorShadeBitmap
        @cursorShadeBitmap = nil
    end
end
FightMenuDisplay.prepend(FightMenuShadeLeakFix)
