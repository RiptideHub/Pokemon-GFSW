#===============================================================================
# Tile Event Stutter Fix
#-------------------------------------------------------------------------------
# Events whose graphic is a map tile (hidden items, candy rocks, boulders...)
# cut their tile out of the map's tileset image. The engine loaded that whole
# tileset from disk for every such event and threw it away straight after
# (RPG::Cache.tileEx disposes it). Big tilesets like Outside (256x35040) take
# 60-90 ms to load, which shows up as a stutter whenever one of those events
# scrolls into view.
#
# This keeps one copy of the current map's tilesets for that purpose, loads it
# while the map is being set up (behind the screen transition), and lets go of
# tilesets the player is no longer near.
#===============================================================================
module TileEventTilesetCache
    @held = {}

    module_function

    def fetch(filename)
        bitmap = hold(filename)
        bitmap.addRef
        return bitmap
    end

    def hold(filename)
        bitmap = @held[filename]
        if bitmap.nil? || bitmap.disposed?
            bitmap = AnimatedBitmap.new("Graphics/Tilesets/" + filename).deanimate
            @held[filename] = bitmap
        end
        return bitmap
    end

    def refresh_for_loaded_maps
        wanted = []
        if $MapFactory && $MapFactory.maps
            $MapFactory.maps.each { |map| wanted.push(map.tileset_name) if map && !nil_or_empty?(map.tileset_name) }
        end
        @held.keys.each do |name|
            next if wanted.include?(name)
            bitmap = @held.delete(name)
            bitmap.dispose if bitmap && !bitmap.disposed?
        end
        wanted.uniq.each { |name| hold(name) }
    end
end

module TileEventStutterFix
    private

    def pbGetTileBitmap(filename, tile_id, hue, width = 1, height = 1)
        return RPG::Cache.tileEx(filename, tile_id, hue, width, height) { |f|
            TileEventTilesetCache.fetch(f)
        }
    end
end
Object.prepend(TileEventStutterFix)

Events.onMapChange += proc { |_sender, _e|
    TileEventTilesetCache.refresh_for_loaded_maps
}
