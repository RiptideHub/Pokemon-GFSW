#===============================================================================
# Pause Menu - logic. Settings and usage are in Settings.rb.
#
# The scene inherits from Chasm's TilingCardsPauseMenu_Scene so every button
# reuses Chasm's own actions (party, bag, options, save/quit, DexNav, debug,
# tribes). Only the look, the animation and the input loop are new.
#===============================================================================
module PauseMenu
    FOLDER = "Graphics/Pictures/PauseMenu/"

    module_function

    def path(name)
        return FOLDER + name
    end

    def custom_image(name)
        return pbResolveBitmap(path(name))
    end

    def frames(seconds)
        return [(seconds * Graphics.frame_rate).round, 1].max
    end

    def ease_out(t)
        t = t.clamp(0.0, 1.0)
        return 1 - (1 - t)**3
    end

    def font_name
        return FONT_NAME || MessageConfig.pbGetSystemFontName
    end

    def tribes_enabled?
        return true unless defined?(TribesSwitch)
        return TribesSwitch.enabled?
    end

    def buttons_left
        return PauseMenu::BUTTON_POSITIONS.map { |pos| pos[0] }.min
    end

    def buttons_top
        return PauseMenu::BUTTON_POSITIONS.map { |pos| pos[1] }.min
    end

    def button_columns
        indexes = (0...PauseMenu::BUTTON_POSITIONS.length).to_a
        columns = indexes.group_by { |i| PauseMenu::BUTTON_POSITIONS[i][0] }
        return columns.keys.sort.map { |x| columns[x].sort_by { |i| PauseMenu::BUTTON_POSITIONS[i][1] } }
    end

    def next_button(index, direction)
        columns = button_columns
        col = columns.index { |c| c.include?(index) }
        column = columns[col]
        row = column.index(index)
        case direction
        when :up   then return column[(row - 1) % column.length]
        when :down then return column[(row + 1) % column.length]
        end
        return index if columns.length < 2
        other = columns[(col + (direction == :left ? -1 : 1)) % columns.length]
        return other[[row, other.length - 1].min]
    end

    def banner_height
        return BANNER_HEIGHT + BANNER_STRIPE + 3
    end

    def panel_left
        return PANEL[0]
    end
end

#===============================================================================
# The menu
#===============================================================================
class PauseMenu_Scene < TilingCardsPauseMenu_Scene
    BUTTON_IDS = [:POKEMON, :BAG, :DOCUMENTS, :INFO, :OPTIONS, :SAVE]

    def initializeMenuButtons
        super
        @chasmButtons = @cardButtons
        labels = {
            :POKEMON => _INTL("Party"),
            :BAG     => _INTL("Bag"),
            :DOCUMENTS => _INTL("Documents"),
            :INFO    => _INTL("Info"),
            :OPTIONS => _INTL("Options"),
            :SAVE    => _INTL("Save"),
        }
        @cardButtons = {}
        BUTTON_IDS.each do |id|
            if id == :DOCUMENTS
                @cardButtons[id] = { :press_proc => proc { |scene| scene.pbDocuments } }
            elsif id == :INFO
                @cardButtons[id] = { :press_proc => proc { |scene| scene.pbInfoMenu } }
            else
                @cardButtons[id] = @chasmButtons[id].dup
            end
            @cardButtons[id][:label] = labels[id]
        end
    end

    #---------------------------------------------------------------------------
    # Setting up and closing
    #---------------------------------------------------------------------------
    def pbStartScene
        initializeMenuButtons
        @ended = false
        @closeAnimated = false
        @bitmaps = []
        @viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
        @viewport.z = 99_999
        $viewport4 = @viewport
        @sprites = {}
        createBlur
        createArt
        @sprites["panel"] = Sprite.new(@viewport)
        @sprites["panel"].z = 2
        drawPanel
        @sprites["buttons"] = Sprite.new(@viewport)
        @sprites["buttons"].bitmap = keep(Bitmap.new(Graphics.width, Graphics.height))
        @sprites["buttons"].z = 3
        @sprites["banner"] = Sprite.new(@viewport)
        @sprites["banner"].z = 4
        loadButtonImages
        @buttonSelectionIndex = defaultCursorPosition.to_i.clamp(0, BUTTON_IDS.length - 1)
        drawButtons
        pbSEPlay("GUI menu open")
        animate(true)
    end

    def pbEndScene
        return if @ended
        animate(false) if @closeAnimated
        @ended = true
        pbDisposeSpriteHash(@sprites)
        @bitmaps.each { |b| b.dispose unless b.disposed? }
        @viewport.dispose
    end

    def ended?
        return @ended
    end

    def keep(bitmap)
        @bitmaps.push(bitmap)
        return bitmap
    end

    def createBlur
        return unless PauseMenu::BLUR_BACKGROUND
        snapshot = Graphics.snap_to_bitmap
        if snapshot.respond_to?(:blur)
            PauseMenu::BLUR_STRENGTH.times { snapshot.blur }
        end
        @sprites["blur"] = Sprite.new(@viewport)
        @sprites["blur"].bitmap = keep(snapshot)
        @sprites["blur"].z = 0
    rescue StandardError => e
        echoln("Pause Menu: couldn't blur the background (#{e.message})")
    end

    def createArt
        info = PauseMenu::ART[$Trainer.trainer_type]
        return unless info
        file = PauseMenu.custom_image(info[0])
        return unless file
        @artX = info[1]
        @sprites["art"] = Sprite.new(@viewport)
        @sprites["art"].bitmap = keep(Bitmap.new(file))
        @sprites["art"].x = info[1]
        @sprites["art"].y = info[2]
        @sprites["art"].z = 1
    end

    def loadButtonImages
        @buttonImages = {}
        ["tile", "tile_selected", "tile_disabled"].each do |name|
            file = PauseMenu.custom_image(name)
            @buttonImages[name] = keep(Bitmap.new(file)) if file
        end
        @icons = {}
        PauseMenu::ICONS.each do |id, name|
            file = PauseMenu.custom_image(name)
            @icons[id] = keep(Bitmap.new(file)) if file
        end
    end

    #---------------------------------------------------------------------------
    # Drawing
    #---------------------------------------------------------------------------
    def shadowText(bitmap, x, y, w, h, text, align, color)
        bitmap.font.color = PauseMenu::TEXT_SHADOW
        bitmap.draw_text(x + 2, y + 2, w, h, text, align)
        bitmap.font.color = color
        bitmap.draw_text(x, y, w, h, text, align)
    end

    def drawPanel
        px, py, pw, ph = PauseMenu::PANEL
        custom = PauseMenu.custom_image("panel")
        if custom
            bitmap = keep(Bitmap.new(custom))
        else
            bitmap = keep(Bitmap.new(pw, ph))
            b = PauseMenu::PANEL_BORDER
            t = PauseMenu::TITLE_HEIGHT
            bitmap.fill_rect(2, 0, pw - 4, ph, PauseMenu::OUTLINE)
            bitmap.fill_rect(0, 2, pw, ph - 4, PauseMenu::OUTLINE)
            bitmap.fill_rect(b, b, pw - b * 2, t, PauseMenu::DARK_GREEN)
            bitmap.fill_rect(b, b + t, pw - b * 2, ph - b * 2 - t, PauseMenu::DARK_GREEN)
            bitmap.fill_rect(b + 4, b + t, pw - b * 2 - 8, ph - b * 2 - t - 4, PauseMenu::GREEN_EDGE)
            bitmap.fill_rect(b + 6, b + t + 2, pw - b * 2 - 12, ph - b * 2 - t - 8, PauseMenu::GREEN)
            bitmap.font.name = PauseMenu.font_name
            bitmap.font.size = PauseMenu::TITLE_FONT_SIZE
            shadowText(bitmap, 0, b + PauseMenu::TITLE_TEXT_Y, pw, t, _INTL(PauseMenu::TITLE_TEXT), 1, PauseMenu::TEXT)
        end
        @sprites["panel"].bitmap = bitmap
        @sprites["panel"].x = px
        @sprites["panel"].y = py
    end

    def drawTile(bitmap, x, y, state)
        image = @buttonImages[state]
        return bitmap.blt(x, y, image, image.rect) if image
        w = PauseMenu::BUTTON_WIDTH
        h = PauseMenu::BUTTON_HEIGHT
        r = PauseMenu::TILE_RIM_WIDTH
        selected = state == "tile_selected"
        if selected
            bitmap.fill_rect(x - 3, y - 1, w + 6, h + 2, PauseMenu::SELECTED_EDGE)
            bitmap.fill_rect(x - 1, y - 3, w + 2, h + 6, PauseMenu::SELECTED_EDGE)
            bitmap.fill_rect(x - 2, y - 2, w + 4, h + 4, PauseMenu::SELECTED)
        end
        rim = PauseMenu::TILE_RIM
        bitmap.fill_rect(x + 2, y, w - 4, h, rim)
        bitmap.fill_rect(x, y + 2, w, h - 4, rim)
        top    = state == "tile_disabled" ? PauseMenu::DISABLED_TOP : PauseMenu::TILE_TOP
        bottom = state == "tile_disabled" ? PauseMenu::DISABLED_BOTTOM : PauseMenu::TILE_BOTTOM
        inner = h - r * 2
        bitmap.fill_rect(x + r, y + r, w - r * 2, inner, bottom)
        bitmap.fill_rect(x + r, y + r, w - r * 2, inner * 11 / 20, top)
        bitmap.fill_rect(x + r, y + r + inner * 11 / 20 + 3, w - r * 2, 3, top)
    end

    def drawButtons
        return if @ended
        drawBanner
        bitmap = @sprites["buttons"].bitmap
        bitmap.clear
        bitmap.font.name = PauseMenu.font_name
        bitmap.font.size = PauseMenu::LABEL_FONT_SIZE
        BUTTON_IDS.each_with_index do |id, index|
            x, y = PauseMenu::BUTTON_POSITIONS[index]
            w = PauseMenu::BUTTON_WIDTH
            h = PauseMenu::BUTTON_HEIGHT
            active = buttonActive?(id)
            selected = index == @buttonSelectionIndex
            state = !active ? "tile_disabled" : (selected ? "tile_selected" : "tile")
            drawTile(bitmap, x, y, state)
            icon = @icons[id]
            if icon
                if active
                    bitmap.blt(x + (w - icon.width) / 2, y + (h - icon.height) / 2, icon, icon.rect)
                else
                    bitmap.blt(x + (w - icon.width) / 2, y + (h - icon.height) / 2, icon, icon.rect, 110)
                end
            end
            color = !active ? PauseMenu::DISABLED_TEXT : (selected ? PauseMenu::SELECTED_TEXT : PauseMenu::TEXT)
            shadowText(bitmap, x - 12, y + h + 4, w + 24, PauseMenu::LABEL_HEIGHT, @cardButtons[id][:label], 1, color)
        end
    end

    def drawBanner
        sprite = @sprites["banner"]
        sprite.bitmap.dispose if sprite.bitmap && !sprite.bitmap.disposed?
        custom = PauseMenu.custom_image("banner")
        if custom
            bitmap = Bitmap.new(custom)
        else
            w = Graphics.width
            h = PauseMenu::BANNER_HEIGHT
            s = PauseMenu::BANNER_STRIPE
            bitmap = Bitmap.new(w, PauseMenu.banner_height)
            bitmap.fill_rect(0, 0, w, h + s + 3, PauseMenu::OUTLINE)
            bitmap.fill_rect(0, 0, w, h, PauseMenu::DARK_GREEN)
            bitmap.fill_rect(0, h, w, s, PauseMenu::GREEN)
        end
        bitmap.font.name = PauseMenu.font_name
        bitmap.font.size = PauseMenu::NAME_FONT_SIZE
        nx, ny, nw, nh = PauseMenu::NAME_POSITION
        shadowText(bitmap, nx, ny, nw, nh, $Trainer.name, 0, PauseMenu::TEXT)
        bitmap.font.size = PauseMenu::MONEY_FONT_SIZE
        mx, my, mw, mh = PauseMenu::MONEY_POSITION
        shadowText(bitmap, mx, my, mw, mh, _INTL("${1}", $Trainer.money.to_s_formatted), 2, PauseMenu::TEXT)
        sprite.bitmap = bitmap
    end

    #---------------------------------------------------------------------------
    # Opening and closing animation
    #---------------------------------------------------------------------------
    def animate(opening)
        slide = PauseMenu.frames(PauseMenu::SLIDE_TIME)
        stagger = PauseMenu.frames(PauseMenu::STAGGER)
        delays = opening ? { :banner => 0, :buttons => stagger, :art => stagger * 2 } :
                           { :art => 0, :buttons => stagger, :banner => stagger }
        total = delays.values.max + slide
        (0..total).each do |frame|
            progress = {}
            delays.each do |piece, delay|
                t = PauseMenu.ease_out((frame - delay).to_f / slide)
                progress[piece] = opening ? t : 1 - t
            end
            placePieces(progress)
            Graphics.update
        end
    end

    def placePieces(progress)
        out = 1 - progress[:banner]
        @sprites["banner"].y = (-PauseMenu.banner_height * out).round
        out = 1 - progress[:buttons]
        shift = ((Graphics.width - PauseMenu.panel_left) * out).round
        @sprites["buttons"].x = shift
        @sprites["panel"].x = PauseMenu::PANEL[0] + shift
        art = @sprites["art"]
        if art
            out = 1 - progress[:art]
            art.x = (@artX - (@artX + art.bitmap.width) * out).round
        end
    end

    #---------------------------------------------------------------------------
    # Input
    #---------------------------------------------------------------------------
    def promptButtons
        count = BUTTON_IDS.length
        loop do
            Graphics.update
            Input.update
            return if @ended
            previous = @buttonSelectionIndex
            if Input.trigger?(Input::BACK)
                onMenuClose
                pbPlayCloseMenuSE
                @closeAnimated = true
                return
            elsif Input.trigger?(Input::USE)
                unless buttonActive?(@buttonSelectionIndex)
                    pbPlayBuzzerSE
                    next
                end
                closeMenu = pressButton(@buttonSelectionIndex)
                if @ended || closeMenu
                    onMenuClose
                    return
                end
            elsif Input.repeat?(Input::UP)
                @buttonSelectionIndex = PauseMenu.next_button(@buttonSelectionIndex, :up)
            elsif Input.repeat?(Input::DOWN)
                @buttonSelectionIndex = PauseMenu.next_button(@buttonSelectionIndex, :down)
            elsif Input.repeat?(Input::LEFT)
                @buttonSelectionIndex = PauseMenu.next_button(@buttonSelectionIndex, :left)
            elsif Input.repeat?(Input::RIGHT)
                @buttonSelectionIndex = PauseMenu.next_button(@buttonSelectionIndex, :right)
            end
            if @buttonSelectionIndex != previous
                pbPlayCursorSE
                drawButtons
            end
        end
    end

    def pbShowMenu
        @sprites.each_value { |s| s.visible = true unless s.disposed? }
    end

    def pbHideMenu
        @sprites.each_value { |s| s.visible = false unless s.disposed? }
    end

    def visible=(value)
        value ? pbShowMenu : pbHideMenu
    end

    def update
        @sprites.each_value { |s| s.update unless s.disposed? }
    end

    #---------------------------------------------------------------------------
    # Documents list
    #---------------------------------------------------------------------------
    def pbDocuments
        pbPlayDecisionSE
        entries = documentEntries
        window = Window_CommandPokemon.new(entries.map { |e| e[0] })
        window.viewport = @viewport
        window.z = 10
        window.index = (@infoIndex || 0).clamp(0, entries.length - 1)
        window.x = [PauseMenu.panel_left - window.width - 4, 0].max
        window.y = PauseMenu::PANEL[1]
        closeMenu = false
        loop do
            window.update
            Graphics.update
            Input.update
            if Input.trigger?(Input::BACK)
                pbPlayCloseMenuSE
                break
            elsif Input.trigger?(Input::USE)
                @infoIndex = window.index
                action = entries[window.index][1]
                if action.nil?
                    pbPlayCloseMenuSE
                    break
                end
                window.visible = false
                result = action.call
                if @ended || result == true
                    closeMenu = true
                    break
                end
                entries = documentEntries
                window.commands = entries.map { |e| e[0] }
                window.index = window.index.clamp(0, entries.length - 1)
                window.visible = true
            end
        end
        window.dispose
        return closeMenu
    end

    def documentEntries
        list2 = []
        list2.push([_INTL("MasterDex"), proc {
            pbFadeOutIn {
                screen = PokemonPokedexScreen.new(PokemonPokedex_Scene.new)
                screen.pbStartScreen
                drawButtons
            }
        }])
        list2.push([_INTL("MoveDex"), proc { openMoveDex }])
        list2.push([_INTL("Battle Guide"), proc { showBattleGuide }])
        if PauseMenu.tribes_enabled? && @chasmButtons[:TRIBAL_BONUS]
            list2.push([_INTL("Tribes"), proc { @chasmButtons[:TRIBAL_BONUS][:press_proc].call(self) }])
        end
        if @chasmButtons[:DEXNAV] && dexNavActive?
            list2.push([_INTL("DexNav"), proc { @chasmButtons[:DEXNAV][:press_proc].call(self) }])
        end
        list2.push([_INTL("Cancel"), nil])
        return list2
    end

    #---------------------------------------------------------------------------
    # Info list
    #---------------------------------------------------------------------------
    def pbInfoMenu
        pbPlayDecisionSE
        entries = infoEntries
        window = Window_CommandPokemon.new(entries.map { |e| e[0] })
        window.viewport = @viewport
        window.z = 10
        window.index = (@infoIndex || 0).clamp(0, entries.length - 1)
        window.x = [PauseMenu.panel_left - window.width - 4, 0].max
        window.y = PauseMenu::PANEL[1]
        closeMenu = false
        loop do
            window.update
            Graphics.update
            Input.update
            if Input.trigger?(Input::BACK)
                pbPlayCloseMenuSE
                break
            elsif Input.trigger?(Input::USE)
                @infoIndex = window.index
                action = entries[window.index][1]
                if action.nil?
                    pbPlayCloseMenuSE
                    break
                end
                window.visible = false
                result = action.call
                if @ended || result == true
                    closeMenu = true
                    break
                end
                entries = infoEntries
                window.commands = entries.map { |e| e[0] }
                window.index = window.index.clamp(0, entries.length - 1)
                window.visible = true
            end
        end
        window.dispose
        return closeMenu
    end

    def infoEntries
        list = []
        list.push([_INTL("{1}'s Card", $Trainer.name), proc {
            pbPlayDecisionSE
            pbFadeOutIn {
                screen = PokemonTrainerCardScreen.new(PokemonTrainerCard_Scene.new)
                screen.pbStartScreen
                drawButtons
            }
        }])
        if LEVEL_CAPS_USED && getLevelCap > 0 && $Trainer.party_count > 0
            list.push([_INTL("Level Cap"), proc { showLevelCapInfo }])
        end
        if defined?($main_quest_tracker) && $main_quest_tracker
            list.push([_INTL("What Next?"), proc {
                pbMessage("\\l[7]<b>" + $main_quest_tracker.getCurrentStageName() + "</b>\n" + $main_quest_tracker.getCurrentStageHelp())
            }])
        end
        list.push([_INTL("Quest Log"), proc {
            pbPlayDecisionSE
            pbFadeOutIn {
                screen = QuestList_Screen.new(QuestList_Scene.new)
                screen.pbStartScreen
                drawButtons
            }
        }])
        if $DEBUG && @chasmButtons[:DEBUG]
            list.push([_INTL("Debug"), proc { @chasmButtons[:DEBUG][:press_proc].call(self) }])
        end
        list.push([_INTL("Cancel"), nil])
        return list
    end
	
    def showLevelCapInfo
        cap = getLevelCap
        msgwindow = pbCreateMessageWindow
        pbMessageDisplay(msgwindow, _INTL("The current level cap is {1}.", cap))
        if cap == GameData::GrowthRate.max_level
            pbMessageDisplay(msgwindow, _INTL("This is the final level cap. It cannot be raised.", cap))
        else
            case RARE_CANDY_LEVEL_CAP_BEHAVIOUR
            when :SAME_CAP
                pbMessageDisplay(msgwindow, _INTL("Once at level {1}, your Pokémon cannot gain experience or have Candies used on them.", cap))
            when :SEPARATE_CAP
                pbMessageDisplay(msgwindow, _INTL("Once at level {1}, your Pokémon cannot gain experience or have EXP Candies used on them.", cap))
                pbMessageDisplay(msgwindow, _INTL("Rare Candies can be used, but only {1} times, up to level {2}.", RARE_CANDY_LEVEL_CAP_OFFSET, getRareCandyLevelCap))
            when :IGNORE_CAP
                pbMessageDisplay(msgwindow, _INTL("Once at level {1}, your Pokémon cannot gain experience or have EXP Candies used on them.", cap))
                pbMessageDisplay(msgwindow, _INTL("Rare Candies can still be used, however."))
            end
            pbMessageDisplay(msgwindow, _INTL("The level cap can be raised by reading Battle Reports (a consumable item)."))
            pbMessageDisplay(msgwindow, _INTL("You'll earn Battle Reports after defeating Gym Leaders and major story battles."))
        end
        pbDisposeMessageWindow(msgwindow)
    end
end

#===============================================================================
#fucking f12 fix
#===============================================================================
class Scene_Map
    pause_menu_current = (instance_method(:call_menu) rescue nil)
    unless method_defined?(:pause_menu_original_call_menu) && pause_menu_current &&
           pause_menu_current.source_location.to_a[0] == __FILE__
        alias pause_menu_original_call_menu call_menu
    end

    def call_menu
        return pause_menu_original_call_menu unless PauseMenu::ENABLED
        $game_temp.menu_calling = false
        $game_temp.in_menu = true
        $game_player.straighten
        $game_map.update
        screen = TilingCardsPauseMenu.new(PauseMenu_Scene.new)
        screen.pbStartPokemonMenu
        $game_temp.in_menu = false
    end
end
