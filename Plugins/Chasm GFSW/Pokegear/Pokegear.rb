#===============================================================================
# Pokégear: a themed menu with the Trainer Card, Quest Log, Radio (placeholder),
# Region Map (view only), PC Box (full PC, anywhere team editing is allowed)
# and a shop whose stock grows with badges. The chosen theme is saved.
# PokegearMenu.open shows it; PokegearMenu.run(:id) runs one app.
#===============================================================================
class PokemonGlobalMetadata
    attr_writer :pokegear_theme

    def pokegear_theme
        @pokegear_theme = PokegearMenu::DEFAULT_THEME if @pokegear_theme.nil?
        return @pokegear_theme
    end
end

module PokegearMenu
    FOLDER = "Graphics/Pictures/Pokegear/"

    def self.theme
        t = $PokemonGlobal ? $PokemonGlobal.pokegear_theme.to_i : DEFAULT_THEME
        return t.clamp(0, THEMES.length - 1)
    end

    def self.theme=(value)
        $PokemonGlobal.pokegear_theme = value if $PokemonGlobal
    end

    def self.theme_file(file, t = theme)
        return FOLDER + THEMES[t][2] + "/" + file
    end

    def self.open
        pbFadeOutIn {
            scene = Scene.new
            scene.main
        }
    end

    def self.badges
        return $Trainer && $Trainer.respond_to?(:badge_count) ? $Trainer.badge_count : 0
    end

    def self.shop_stock
        stock = []
        SHOP_STOCK.each do |need, items|
            next if badges < need
            items.each { |item| stock.push(item) if GameData::Item.exists?(item) && !stock.include?(item) }
        end
        return stock
    end

    def self.run(id)
        case id
        when :card
            pbFadeOutIn {
                screen = PokemonTrainerCardScreen.new(PokemonTrainerCard_Scene.new)
                screen.pbStartScreen
            }
        when :quest
            if defined?(QuestList_Screen)
                pbFadeOutIn {
                    screen = QuestList_Screen.new(QuestList_Scene.new)
                    screen.pbStartScreen
                }
            else
                pbMessage(_INTL("There are no quests to show."))
            end
        when :radio
            pbMessage(_INTL(RADIO_TEXT))
        when :map
            pbFadeOutIn {
                scene = PokemonRegionMap_Scene.new(-1, false)
                scene.pbStartScene(false)
                scene.pbMapScene
                scene.pbEndScene
            }
        when :pc
            if defined?(teamEditingAllowed?) && !teamEditingAllowed?
                showNoTeamEditingMessage
                return
            end
            pbFadeOutIn {
                scene = PokemonStorageScene.new
                screen = PokemonStorageScreen.new(scene, $PokemonStorage)
                screen.pbStartScreen(0)
            }
        when :shop
            stock = shop_stock
            if stock.empty?
                pbMessage(_INTL("The shop has nothing to sell right now."))
            else
                keep_camera { pbPokemonMart(stock, _INTL(SHOP_SPEECH), true) }
            end
        end
    end

    def self.keep_camera
        map = $game_map
        saved = map ? [map.display_x, map.display_y] : nil
        yield
    ensure
        if map && saved
            map.instance_variable_set(:@scroll_rest, 0)
            map.display_x = saved[0]
            map.display_y = saved[1]
        end
    end

    class Scene
        def main
            @viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
            @viewport.z = 99_999
            @sprites = {}
            @index = 0
            @picking = false
            @sprites["bg"] = Sprite.new(@viewport)
            @sprites["buttons"] = Sprite.new(@viewport)
            @sprites["buttons"].bitmap = Bitmap.new(Graphics.width, Graphics.height)
            @sprites["text"] = Sprite.new(@viewport)
            @sprites["text"].bitmap = Bitmap.new(Graphics.width, Graphics.height)
            @sprites["text"].z = 2
            @icons = {}
            APPS.each { |app| @icons[app[2]] = load_bitmap(FOLDER + app[2]) }
            THEMES.each { |t| @icons[t[1]] = load_bitmap(FOLDER + t[1]) }
            load_theme
            redraw
            loop do
                Graphics.update
                Input.update
                redraw_text if Graphics.frame_count % Graphics.frame_rate == 0
                if @picking
                    break if pick_theme_input == :quit
                else
                    break if menu_input == :quit
                end
            end
            dispose
        end

        def load_bitmap(path)
            return pbResolveBitmap(path) ? Bitmap.new(path) : nil
        end

        def load_theme(t = PokegearMenu.theme)
            @shown_theme = t
            @theme_bitmaps.each_value { |b| b.dispose if b && !b.disposed? } if @theme_bitmaps
            @theme_bitmaps = {}
            ["bg", "icon_button", "icon_theme_button", "watch"].each do |f|
                @theme_bitmaps[f] = load_bitmap(PokegearMenu.theme_file(f, t))
            end
            @sprites["bg"].bitmap = @theme_bitmaps["bg"]
        end

        def menu_input
            old = @index
            if Input.trigger?(Input::BACK)
                pbPlayCloseMenuSE
                return :quit
            elsif Input.trigger?(Input::USE)
                pbPlayDecisionSE
                if @index == APPS.length
                    @picking = true
                    @before = @shown_theme
                    redraw
                else
                    @sprites["text"].visible = false
                    PokegearMenu.run(APPS[@index][0])
                    @sprites["text"].visible = true
                    redraw
                end
            elsif Input.repeat?(Input::LEFT)
                @index -= 1 if @index < APPS.length && @index % 3 > 0
            elsif Input.repeat?(Input::RIGHT)
                @index += 1 if @index < APPS.length && @index % 3 < 2 && @index + 1 < APPS.length
            elsif Input.repeat?(Input::UP)
                if @index == APPS.length
                    @index = [APPS.length - 2, 0].max
                elsif @index >= 3
                    @index -= 3
                end
            elsif Input.repeat?(Input::DOWN)
                if @index < APPS.length
                    @index = @index + 3 < APPS.length ? @index + 3 : APPS.length
                end
            end
            if @index != old
                pbPlayCursorSE
                redraw
            end
            return nil
        end

        def pick_theme_input
            if Input.trigger?(Input::BACK)
                pbPlayCancelSE
                load_theme(@before)
                @picking = false
                redraw
            elsif Input.trigger?(Input::USE)
                pbPlayDecisionSE
                PokegearMenu.theme = @shown_theme
                @picking = false
                redraw
            elsif Input.repeat?(Input::LEFT) || Input.repeat?(Input::RIGHT)
                step = Input.repeat?(Input::LEFT) ? -1 : 1
                pbPlayCursorSE
                load_theme((@shown_theme + step) % THEMES.length)
                redraw
            end
            return nil
        end

        def redraw
            b = @sprites["buttons"].bitmap
            b.clear
            button = @theme_bitmaps["icon_button"]
            BUTTON_POSITIONS.each_with_index do |(x, y), i|
                break if i >= APPS.length
                if button
                    h = button.height / 2
                    b.blt(x, y, button, Rect.new(0, i == @index ? h : 0, button.width, h))
                end
                icon = @icons[APPS[i][2]]
                b.blt(x + 69 - icon.width / 2, y + 26 - icon.height / 2, icon, icon.rect) if icon
            end
            tb = @theme_bitmaps["icon_theme_button"]
            tx, ty = THEME_BUTTON
            if tb
                h = tb.height / 2
                b.blt(tx, ty, tb, Rect.new(0, @index == APPS.length ? h : 0, tb.width, h))
            end
            ticon = @icons[THEMES[@shown_theme][1]]
            b.blt(tx + 69 - ticon.width / 2, ty + 34 - ticon.height / 2, ticon, ticon.rect) if ticon
            watch = @theme_bitmaps["watch"]
            if watch
                b.blt(CLOCK_POSITION[0], CLOCK_POSITION[1], watch, watch.rect)
                b.blt(NAME_POSITION[0], NAME_POSITION[1], watch, watch.rect)
            end
            redraw_text
        end

        def clock_text
            now = pbGetTimeNow
            days = [_INTL("SUN"), _INTL("MON"), _INTL("TUE"), _INTL("WED"), _INTL("THU"), _INTL("FRI"), _INTL("SAT")]
            return sprintf("%s  %02d:%02d", days[now.wday], now.hour, now.min)
        end

        def name_text
            if @picking
                return "< " + _INTL(THEMES[@shown_theme][0]) + " >"
            end
            return @index < APPS.length ? _INTL(APPS[@index][1]) : _INTL("Theme")
        end

        def redraw_text
            t = @sprites["text"].bitmap
            t.clear
            pbSetSystemFont(t)
            t.font.size = FONT_SIZE
            colors = THEME_TEXT[@shown_theme] || THEME_TEXT[0]
            base = Color.new(*colors[0].scan(/../).map { |c| c.to_i(16) })
            shadow = Color.new(*colors[1].scan(/../).map { |c| c.to_i(16) })
            w = 268
            [[CLOCK_POSITION, clock_text], [NAME_POSITION, name_text]].each do |(x, y), text|
                tx = x + (w - t.text_size(text).width) / 2
                pbDrawShadowText(t, tx, y - 2, w, 32, text, base, shadow)
            end
        end

        def dispose
            @sprites.each_value do |s|
                s.bitmap.dispose if s.bitmap && !@theme_bitmaps.values.include?(s.bitmap)
                s.dispose
            end
            @theme_bitmaps.each_value { |b| b.dispose if b && !b.disposed? }
            @icons.each_value { |b| b.dispose if b && !b.disposed? }
            @viewport.dispose
        end
    end
end
