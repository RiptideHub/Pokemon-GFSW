#===============================================================================
# Map Transfer Image Reuse
#-------------------------------------------------------------------------------
# On every map transfer Scene_Map#recreateSpritesets disposes all map sprites
# first, then builds the new ones. Disposing releases the last reference to
# images both maps use (the tileset, its expanded autotiles, the player,
# followers, common NPCs, weather...), so they are freed and then immediately
# loaded from disk again (and the tileset re-wrapped, the autotiles re-expanded).
#
# This keeps one extra reference on those images while the new sprites are
# built, then releases it. Images the new map also uses are reused; the rest are
# freed exactly as before. The tilemap renderer and the image cache are both
# reference counted, so nothing else changes.
#
# Relies on the RPG::Cache.clear fix in BattleLeakFixes.rb (loaded before this
# file): it keeps the images that are still alive in the cache, so the new map
# can find them there.
#===============================================================================
module MapTransferImageReuse
    def recreateSpritesets
        renderer_holds = []
        cache_holds = []
        begin
            if @map_renderer && !@map_renderer.disposed? && @spritesets
                @spritesets.each_value do |spriteset|
                    map = spriteset.map rescue nil
                    next unless map
                    @map_renderer.add_tileset(map.tileset_name)
                    map.autotile_names.each { |name| @map_renderer.add_autotile(name) }
                    @map_renderer.add_extra_autotiles(map.tileset_id)
                    renderer_holds.push([map.tileset_name, map.autotile_names.dup, map.tileset_id])
                end
            end
            cache = RPG::Cache.instance_variable_get(:@cache)
            if cache
                cache.each_value do |bitmap|
                    next unless bitmap.is_a?(BitmapWrapper) && !bitmap.disposed?
                    next if cache_holds.any? { |held| held.equal?(bitmap) }
                    bitmap.addRef
                    cache_holds.push(bitmap)
                end
            end
        rescue StandardError
        end
        super
    ensure
        cache_holds.each { |bitmap| bitmap.dispose unless bitmap.disposed? } if cache_holds
        if renderer_holds && @map_renderer && !@map_renderer.disposed?
            renderer_holds.each do |tileset_name, autotile_names, tileset_id|
                @map_renderer.remove_tileset(tileset_name)
                autotile_names.each { |name| @map_renderer.remove_autotile(name) }
                @map_renderer.remove_extra_autotiles(tileset_id)
            end
        end
    end
end
Scene_Map.prepend(MapTransferImageReuse)
