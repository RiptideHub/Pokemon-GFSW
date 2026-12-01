#===============================================================================
# Seamless day and night: the outdoor tint is worked out every frame (once per
# frame, shared by every sprite) from the in-game clock down to the second, and
# eased between the hourly tones of PBDayNight::HourlyTones with a smooth curve
# that never overshoots them. The timed outdoor weather check keeps its own
# rhythm (UnrealTime::TONE_CHECK_INTERVAL). The forced time tint option and
# indoor maps behave as before.
#===============================================================================
module ImprovementScripts
    module DayNight
        DAY = 24 * 60 * 60

        def self.slopes
            tones = PBDayNight::HourlyTones
            key = tones.map { |t| [t.red, t.green, t.blue, t.gray] }
            return @slopes if @slopes && @slopes_for == key
            @slopes_for = key
            @slopes = [:red, :green, :blue, :gray].map do |channel|
                values = tones.map { |t| t.send(channel).to_f }
                n = values.length
                steps = (0...n).map { |k| values[(k + 1) % n] - values[k] }
                (0...n).map do |k|
                    before = steps[(k - 1) % n]
                    after = steps[k]
                    (before * after <= 0) ? 0.0 : 2.0 / (1.0 / before + 1.0 / after)
                end
            end
            return @slopes
        end

        def self.fill(tone, seconds)
            tones = PBDayNight::HourlyTones
            n = tones.length
            hours = (seconds % DAY) / 3600.0
            k = hours.floor % n
            t = hours - hours.floor
            t2 = t * t
            t3 = t2 * t
            h00 = 2 * t3 - 3 * t2 + 1
            h10 = t3 - 2 * t2 + t
            h01 = -2 * t3 + 3 * t2
            h11 = t3 - t2
            a = tones[k]
            b = tones[(k + 1) % n]
            s = slopes
            tone.red   = h00 * a.red   + h10 * s[0][k] + h01 * b.red   + h11 * s[0][(k + 1) % n]
            tone.green = h00 * a.green + h10 * s[1][k] + h01 * b.green + h11 * s[1][(k + 1) % n]
            tone.blue  = h00 * a.blue  + h10 * s[2][k] + h01 * b.blue  + h11 * s[2][(k + 1) % n]
            tone.gray  = h00 * a.gray  + h10 * s[3][k] + h01 * b.gray  + h11 * s[3][(k + 1) % n]
            return tone
        end

        def self.active?
            return false unless ImprovementScripts::SEAMLESS_DAY_NIGHT && Settings::TIME_SHADING
            return false if defined?($Options) && $Options.respond_to?(:forced_time_tint) && $Options.forced_time_tint != 0
            return false if $game_map && [413, 414].include?($game_map.map_id)
            return false if defined?(Cutscene::TimeLook) && Cutscene::TimeLook.respond_to?(:active?) && Cutscene::TimeLook.active?
            return true
        end

        def self.seconds_now
            now = pbGetTimeNow
            seconds = now.hour * 3600 + now.min * 60 + now.sec + now.subsec.to_f
            if defined?(UnrealTime::TIME_STOPS) && UnrealTime::TIME_STOPS && $PokemonGlobal &&
               $PokemonGlobal.respond_to?(:newFrameCount) && $PokemonGlobal.newFrameCount.is_a?(Integer)
                seconds += (($PokemonGlobal.newFrameCount * UnrealTime::PROPORTION) % Graphics.frame_rate).to_f / Graphics.frame_rate
            end
            return seconds
        end
    end
end

if defined?(PBDayNight::HourlyTones) && defined?(ImprovementScripts::HOURLY_TONES)
    ImprovementScripts::HOURLY_TONES.each do |hour, values|
        PBDayNight::HourlyTones[hour % 24] = Tone.new(*values)
    end
end

class << PBDayNight
    alias improvement_get_tone getTone if ImprovementScripts.wrap?(self, :getTone)
    def getTone
        return improvement_get_tone unless ImprovementScripts::DayNight.active?
        frame = Graphics.frame_count
        return @improvement_tone if @improvement_tone && @improvement_tone_frame == frame
        @improvement_tone_frame = frame
        @improvement_tone ||= Tone.new(0, 0, 0, 0)
        ImprovementScripts::DayNight.fill(@improvement_tone, ImprovementScripts::DayNight.seconds_now)
        if !@dayNightToneLastUpdate ||
           frame - @dayNightToneLastUpdate >= Graphics.frame_rate * UnrealTime::TONE_CHECK_INTERVAL
            @dayNightToneLastUpdate = frame
            applyOutdoorEffects
        end
        return @improvement_tone
    end
end
