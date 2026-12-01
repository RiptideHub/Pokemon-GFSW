#===============================================================================
# Sun rays: one screen-sized light sprite above the map (additive blend, below
# fog and weather) whose colour, strength, position and angle follow the
# in-game clock every frame: from the top-left in the morning, the top-right
# in the afternoon, fading out around noon (sun overhead) while it switches
# sides. With the forced time tint option the rays hold still at that time's
# look (mid-day uses 10:00). Outdoor maps only; fades with weather, the
# Options switch, indoor maps and Director Mode's time look.
#===============================================================================
class Options
    attr_writer :sun_rays

    def sun_rays
        @sun_rays = ImprovementScripts::SUN_RAYS_DEFAULT if @sun_rays.nil?
        return @sun_rays
    end
end

module ImprovementScripts
    module SunRays
        GRAPHIC   = "SunRays"
        OPACITY   = 128
        FADE      = 0.06
        Z         = 2999
        FORCED_HOURS = [nil, 6, 10, 18, 0]
        NOON_GAP     = 1.5
        SIDE_REACH   = 0.3
        SIDE_TILT    = 25.0

        def self.enabled?
            return false unless ImprovementScripts::SUN_RAYS && Settings::TIME_SHADING
            return false if defined?($Options) && $Options.respond_to?(:sun_rays) && $Options.sun_rays != 0
            return true
        end

        def self.outdoors?
            return false unless $game_map
            id = $game_map.map_id
            return @outdoor if @outdoor_map == id
            @outdoor_map = id
            data = GameData::MapMetadata.try_get(id) rescue nil
            @outdoor = !!(data && data.outdoor_map)
            return @outdoor
        end

        def self.shown?
            return false unless enabled? && outdoors?
            return false if [413, 414].include?($game_map.map_id)
            return false if defined?(Cutscene::TimeLook) && Cutscene::TimeLook.respond_to?(:active?) && Cutscene::TimeLook.active?
            return true
        end

        def self.weather_factor
            return 1.0 unless $game_screen && $game_screen.respond_to?(:weather_type)
            type = $game_screen.weather_type || :None
            return ImprovementScripts::SUN_RAYS_WEATHER[type] || 0.0
        end

        def self.forced_hours
            return nil unless defined?($Options) && $Options.respond_to?(:forced_time_tint)
            hour = FORCED_HOURS[$Options.forced_time_tint.to_i]
            return hour && hour.to_f
        end

        def self.hours_now
            forced = forced_hours
            return forced if forced
            if defined?(ImprovementScripts::DayNight)
                return (ImprovementScripts::DayNight.seconds_now % 86_400) / 3600.0
            end
            now = pbGetTimeNow
            return now.hour + now.min / 60.0 + now.sec / 3600.0
        end

        def self.keys
            table = ImprovementScripts::SUN_RAYS_COLORS
            @keys ||= table.keys.sort.map { |h| [h.to_f, table[h].map(&:to_f)] }
            return @keys
        end

        def self.sample(hours)
            list = keys
            return nil if list.empty? || hours <= list[0][0] || hours >= list[-1][0]
            (0...list.length - 1).each do |i|
                h0, v0 = list[i]
                h1, v1 = list[i + 1]
                next unless hours >= h0 && hours <= h1
                t = (hours - h0) / (h1 - h0)
                t = t * t * (3 - 2 * t)
                return (0...4).map { |k| v0[k] + (v1[k] - v0[k]) * t }
            end
            return nil
        end

        def self.path(hours)
            first, last = ImprovementScripts::SUN_RAYS_PATH
            return ((hours - first) / (last - first).to_f).clamp(0.0, 1.0)
        end

        def self.noon
            first, last = ImprovementScripts::SUN_RAYS_PATH
            return (first + last) / 2.0
        end

        def self.noon_factor(hours)
            gap = defined?(ImprovementScripts::SUN_RAYS_NOON_GAP) ? ImprovementScripts::SUN_RAYS_NOON_GAP.to_f : NOON_GAP
            return 1.0 if gap <= 0
            k = ((hours - noon).abs / gap).clamp(0.0, 1.0)
            return k * k * (3 - 2 * k)
        end

        def self.placement(t)
            w = Graphics.width
            if t < 0.5
                k = t / 0.5
                return [-60 + SIDE_REACH * w * k, -SIDE_TILT * k]
            end
            k = (1.0 - t) / 0.5
            return [w + 60 - SIDE_REACH * w * k, -90.0 + SIDE_TILT * k]
        end
    end
end

class SunRaysSprite
    def initialize(viewport)
        @sprite = Sprite.new(viewport)
        @sprite.bitmap = RPG::Cache.load_bitmap("Graphics/Pictures/", ImprovementScripts::SunRays::GRAPHIC) rescue nil
        @sprite.blend_type = 1
        @sprite.z = ImprovementScripts::SunRays::Z
        @sprite.opacity = 0
        @sprite.visible = false
        @level = ImprovementScripts::SunRays.shown? ? 1.0 : 0.0
        @tone = Tone.new(0, 0, 0, 0)
    end

    def disposed?
        return @sprite.nil? || @sprite.disposed?
    end

    def dispose
        return if disposed?
        @sprite.bitmap.dispose if @sprite.bitmap && !@sprite.bitmap.disposed?
        @sprite.dispose
        @sprite = nil
    end

    def update
        return if disposed? || !@sprite.bitmap
        rays = ImprovementScripts::SunRays
        goal = rays.shown? ? rays.weather_factor : 0.0
        @level += (goal - @level) * rays::FADE
        @level = goal if (goal - @level).abs < 0.002
        if @level <= 0
            @sprite.visible = false
            return
        end
        hours = rays.hours_now
        sample = rays.sample(hours)
        if !sample || sample[3] <= 0
            @sprite.visible = false
            return
        end
        frame = Graphics.frame_count
        t = rays.path(hours)
        locked = !rays.forced_hours.nil?
        breathe = locked ? 1.0 : 1.0 + 0.06 * Math.sin(frame / 90.0)
        @sprite.visible = true
        x, angle = rays.placement(t)
        @sprite.x = x
        @sprite.y = -60
        @sprite.angle = angle + (locked ? 0.0 : 0.6 * Math.sin(frame / 240.0))
        @tone.set(sample[0] - 255, sample[1] - 255, sample[2] - 255, 0)
        @sprite.tone = @tone
        @sprite.opacity = (sample[3] / 100.0 * rays::OPACITY * @level * breathe * rays.noon_factor(hours)).clamp(0, 255)
    end
end

class Spriteset_Global
    alias improvement_sun_initialize initialize if ImprovementScripts.wrap?(self, :initialize)
    def initialize
        improvement_sun_initialize
        @improvement_sun_rays = SunRaysSprite.new(Spriteset_Map.viewport)
        @improvement_sun_rays.update
    end

    alias improvement_sun_dispose dispose if ImprovementScripts.wrap?(self, :dispose)
    def dispose
        improvement_sun_dispose
        @improvement_sun_rays.dispose if @improvement_sun_rays
        @improvement_sun_rays = nil
    end

    alias improvement_sun_update update if ImprovementScripts.wrap?(self, :update)
    def update
        improvement_sun_update
        @improvement_sun_rays.update if @improvement_sun_rays
    end
end

if defined?(PokemonOption_Scene_AdvancedGraphics)
    class PokemonOption_Scene_AdvancedGraphics
        alias improvement_sun_add_on_options pbAddOnOptions if ImprovementScripts.wrap?(self, :pbAddOnOptions)
        def pbAddOnOptions(options)
            options = improvement_sun_add_on_options(options)
            return options unless ImprovementScripts::SUN_RAYS
            options.push(EnumOption.new(
                _INTL("Sun Rays"),
                _INTL("Whether soft sunlight shines on outdoor maps during the day."),
                [_INTL("On"), _INTL("Off")],
                proc { $Options.sun_rays },
                proc { |value| $Options.sun_rays = value }
            ))
            return options
        end
    end
end
