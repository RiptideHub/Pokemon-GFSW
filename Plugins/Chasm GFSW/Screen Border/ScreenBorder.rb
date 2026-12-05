#===============================================================================
# Screen Border: the real screen is wider than the game (Settings::SCREEN_WIDTH
# + 2 x WIDTH). Everything the game draws is moved right by WIDTH: viewports,
# and sprites without a viewport (windows are made of sprites). The game keeps
# seeing its own size (Graphics.width/height, viewport rects, sprite x, mouse,
# snapshots), so no scene needs changing. A border sprite on top of everything
# shows the art in the side strips. Any other screen size (editors, selfies)
# turns the border off while it lasts.
#===============================================================================
class Options
    attr_writer :screen_border

    def screen_border
        @screen_border = ScreenBorder::DEFAULT if @screen_border.nil?
        return @screen_border
    end
end

module ScreenBorder
    Z = 1_000_000_000

    class << self
        attr_reader :offset
    end
    @offset ||= 0
    @real_rect ||= Viewport.instance_method(:rect)
    @real_resize ||= Graphics.method(:resize_screen)
    @real_width ||= Graphics.method(:width)
    @real_height ||= Graphics.method(:height)
    @real_snap ||= Graphics.method(:snap_to_bitmap)
    @real_mouse_x ||= Input.method(:mouse_x) if Input.respond_to?(:mouse_x)

    def self.real_rect(viewport)
        return @real_rect.bind(viewport).call
    end

    def self.raw?
        return @raw
    end

    def self.raw
        @raw = true
        yield
    ensure
        @raw = false
    end

    def self.logical_size
        return @logical || [@real_width.call, @real_height.call]
    end

    def self.chosen
        index = 0
        index = $Options.screen_border.to_i if defined?($Options) && $Options.respond_to?(:screen_border)
        return BORDERS[index] || BORDERS[0]
    end

    def self.wanted?(w, h)
        return ENABLED && WIDTH > 0 && w == Settings::SCREEN_WIDTH && h == Settings::SCREEN_HEIGHT
    end

    def self.resize(w, h)
        @logical = [w, h]
        new_offset = wanted?(w, h) ? WIDTH : 0
        @real_resize.call(w + 2 * new_offset, h)
        relayout(new_offset) if new_offset != @offset
        draw
    end

    def self.relayout(new_offset)
        @offset = new_offset
        ObjectSpace.each_object(Viewport) do |v|
            next if v.disposed? || v.instance_variable_get(:@__sb_raw)
            v.__sb_apply
        end
        ObjectSpace.each_object(Sprite) do |s|
            next if s.disposed? || s.viewport
            s.x = s.x
        end
    end

    def self.draw
        w, h = logical_size
        if @offset == 0
            @sprite.visible = false if @sprite && !@sprite.disposed?
            return
        end
        if !@viewport || @viewport.disposed?
            raw { @viewport = Viewport.new(0, 0, w + 2 * @offset, h) }
            @viewport.instance_variable_set(:@__sb_raw, true)
            @viewport.z = Z
            @sprite = nil
        end
        @real_rect.bind(@viewport).call.set(0, 0, w + 2 * @offset, h)
        @sprite = Sprite.new(@viewport) if !@sprite || @sprite.disposed?
        @sprite.bitmap.dispose if @sprite.bitmap && !@sprite.bitmap.disposed?
        @sprite.bitmap = make_bitmap(w + 2 * @offset, h)
        @sprite.visible = true
        @drawn = chosen
    end

    def self.make_bitmap(full_w, h)
        bitmap = Bitmap.new(full_w, h)
        file = chosen[1]
        art = nil
        art = (Bitmap.new("Graphics/Pictures/Borders/#{file}") rescue nil) if file
        if art
            bitmap.stretch_blt(Rect.new(0, 0, full_w, h), art, Rect.new(0, 0, art.width, art.height))
            art.dispose
        else
            bitmap.fill_rect(0, 0, full_w, h, Color.new(0, 0, 0))
        end
        bitmap.clear_rect(@offset, 0, full_w - 2 * @offset, h)
        return bitmap
    end

    def self.ensure_drawn
        return if @offset == 0
        draw if !@sprite || @sprite.disposed? || !@viewport || @viewport.disposed? || @drawn != chosen
    end

    def self.snap
        full = @real_snap.call
        return full if @offset == 0
        w, h = logical_size
        cut = Bitmap.new(w, h)
        cut.blt(0, 0, full, Rect.new(@offset, 0, w, h))
        full.dispose
        return cut
    end

    class LogicalRect < Rect
        def __sb_owner=(viewport)
            @__sb_owner = viewport
        end

        def set(*args)
            super
            @__sb_owner.__sb_apply if @__sb_owner
            return self
        end

        def x=(v)
            super
            @__sb_owner.__sb_apply if @__sb_owner
        end

        def y=(v)
            super
            @__sb_owner.__sb_apply if @__sb_owner
        end

        def width=(v)
            super
            @__sb_owner.__sb_apply if @__sb_owner
        end

        def height=(v)
            super
            @__sb_owner.__sb_apply if @__sb_owner
        end

        def empty
            super
            @__sb_owner.__sb_apply if @__sb_owner
            return self
        end
    end

    module ViewportHook
        def initialize(*args)
            if ScreenBorder.raw?
                super(*args)
                return
            end
            if args.length == 4
                r = args
            elsif args[0].is_a?(Rect)
                r = [args[0].x, args[0].y, args[0].width, args[0].height]
            else
                r = [0, 0, *ScreenBorder.logical_size]
            end
            super(r[0] + ScreenBorder.offset, r[1], r[2], r[3])
            @__sb_rect = ScreenBorder::LogicalRect.new(*r)
            @__sb_rect.__sb_owner = self
        end

        def rect
            return super if @__sb_raw
            __sb_adopt
            return @__sb_rect
        end

        def rect=(value)
            return super if @__sb_raw
            __sb_adopt
            @__sb_rect.__sb_owner = nil
            @__sb_rect.set(value.x, value.y, value.width, value.height)
            @__sb_rect.__sb_owner = self
            __sb_apply
        end

        def __sb_adopt
            return if @__sb_rect
            real = ScreenBorder.real_rect(self)
            @__sb_rect = ScreenBorder::LogicalRect.new(real.x, real.y, real.width, real.height)
            @__sb_rect.__sb_owner = self
        end

        def __sb_apply
            return if @__sb_raw || disposed?
            __sb_adopt
            r = @__sb_rect
            ScreenBorder.real_rect(self).set(r.x + ScreenBorder.offset, r.y, r.width, r.height)
        end
    end

    module SpriteHook
        def initialize(*args)
            super
            self.x = 0 if args[0].nil? && ScreenBorder.offset != 0
        end

        def x
            return @__sb_x.nil? ? super : @__sb_x
        end

        def x=(value)
            if viewport.nil?
                @__sb_x = value
                super(value + ScreenBorder.offset)
            else
                @__sb_x = nil
                super(value)
            end
        end

        def viewport=(value)
            old = x
            super
            self.x = old
        end
    end

    module GraphicsHook
        def width
            return ScreenBorder.logical_size[0]
        end

        def height
            return ScreenBorder.logical_size[1]
        end

        def resize_screen(w, h)
            ScreenBorder.resize(w, h)
        end

        def snap_to_bitmap
            return ScreenBorder.snap
        end
    end

    module InputHook
        def mouse_x
            v = super
            return v - ScreenBorder.offset
        end
    end
end

Viewport.prepend(ScreenBorder::ViewportHook)
Sprite.prepend(ScreenBorder::SpriteHook)
Graphics.singleton_class.prepend(ScreenBorder::GraphicsHook)
Input.singleton_class.prepend(ScreenBorder::InputHook) if Input.respond_to?(:mouse_x)

ObjectSpace.each_object(Viewport) do |v|
    next if v.disposed? || v.instance_variable_get(:@__sb_raw)
    v.__sb_adopt
end

module Graphics
    class << self
        alias screen_border_update update unless method_defined?(:screen_border_update)
        def update
            ScreenBorder.ensure_drawn
            screen_border_update
        end
    end
end

if Graphics.width == Settings::SCREEN_WIDTH && Graphics.height == Settings::SCREEN_HEIGHT
    ScreenBorder.resize(Settings::SCREEN_WIDTH, Settings::SCREEN_HEIGHT)
end

if defined?(PokemonOption_Scene_AdvancedGraphics)
    class PokemonOption_Scene_AdvancedGraphics
        alias screen_border_add_on_options pbAddOnOptions if ImprovementScripts.wrap?(self, :pbAddOnOptions)
        def pbAddOnOptions(options)
            options = screen_border_add_on_options(options)
            return options unless ScreenBorder::ENABLED && ScreenBorder::BORDERS.length > 1
            options.push(EnumOption.new(
                _INTL("Screen Border"),
                _INTL("The art shown on both sides of the game screen."),
                ScreenBorder::BORDERS.map { |b| _INTL(b[0]) },
                proc { [$Options.screen_border.to_i, ScreenBorder::BORDERS.length - 1].min },
                proc { |value| $Options.screen_border = value }
            ))
            return options
        end
    end
end
