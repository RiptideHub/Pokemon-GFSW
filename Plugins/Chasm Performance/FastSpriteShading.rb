#===============================================================================
# Fast Sprite Shading
#-------------------------------------------------------------------------------
# shade_change (BitmapHueShifts.rb) gives each Pokemon its small brightness and
# contrast variation. It runs on every Pokemon sprite that is loaded while
# colour shifts are on (battle send-outs, summary, party...) and does it pixel
# by pixel with get_pixel / set_pixel: about 16-18 ms per sprite.
#
# The formula treats red, green and blue separately and the same way, so the
# result for each channel value 0-255 can be computed once into a table (with
# exactly the same Float operations as the original), then applied to the raw
# RGBA bytes. Fully transparent pixels are skipped like in the original. The
# output is identical pixel for pixel; it is just faster.
#
# Falls back to the original code for any bitmap this can't handle.
#===============================================================================
module FastSpriteShading
    @tables = {}
    IDENTITY = (0..255).to_a.freeze

    def self.table(shift)
        return @tables[shift] ||= begin
            shiftMult = 1 + shift / 255.0
            contrastShift = (shift * (1.0/2.0)).abs
            contrastFactor = (259.0 * (contrastShift + 255.0)) / (255.0 * (259.0 - contrastShift));
            (0..255).map do |value|
                v = value.to_f * shiftMult
                v = (contrastFactor * (v - 128) + 128)
                [[v.round, 0].max, 255].min
            end.freeze
        end
    end

    def self.shifted_table(shift, bits)
        key = [shift, bits]
        return @tables[key] ||= self.table(shift).map { |v| v << bits }.freeze
    end

    def self.usable?(bitmap)
        return false unless bitmap.is_a?(Bitmap) && !bitmap.disposed?
        return false unless bitmap.respond_to?(:raw_data) && bitmap.respond_to?(:raw_data=)
        return false if bitmap.respond_to?(:mega?) && bitmap.mega?
        return false if bitmap.respond_to?(:animated?) && bitmap.animated?
        return true
    end

    def self.apply(bitmap, shift)
        table = self.table(shift)
        return if table == IDENTITY
        pixels = bitmap.raw_data.unpack("V*")
        green = self.shifted_table(shift, 8)
        blue  = self.shifted_table(shift, 16)
        i = 0
        n = pixels.length
        while i < n
            px = pixels[i]
            if px >= 0x01000000
                pixels[i] = (px & 0xFF000000) | table[px & 0xFF] | green[(px >> 8) & 0xFF] | blue[(px >> 16) & 0xFF]
            end
            i += 1
        end
        bitmap.raw_data = pixels.pack("V*")
    end
end

module FastSpriteShadingHook
    private

    def shade_change(bitmap, shift)
        return super unless shift.is_a?(Numeric) && FastSpriteShading.usable?(bitmap)
        FastSpriteShading.apply(bitmap, shift)
    end
end
Object.prepend(FastSpriteShadingHook)
