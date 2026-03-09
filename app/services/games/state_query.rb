module Games
  class StateQuery
    def self.look_around(game)
      new(game).look_around
    end

    def self.check_stats(game)
      new(game).check_stats
    end

    def self.check_map(game)
      new(game).check_map
    end

    def self.get_game_log(game, last_n: 10)
      new(game).get_game_log(last_n)
    end

    def initialize(game)
      @game = game
      @hero = game.hero
    end

    def look_around
      lines = []
      lines << "You are at position (#{@hero.x}, #{@hero.y})."

      hero_tile = @game.tiles.find_by(x: @hero.x, y: @hero.y)
      lines << "Standing on: #{describe_tile_type(hero_tile)}."

      if @hero.in_combat?
        monster = @game.monsters.alive.find_by(x: @hero.x, y: @hero.y)
        lines << "IN COMBAT with #{monster.monster_type} (HP: #{monster.hp}, ATK: #{monster.atk}, DEF: #{monster.defense})!" if monster
      end

      visible_tiles = @game.tiles.where(visibility: :visible)
      nearby = { monsters: [], items: [], doors: [], shrines: [] }

      visible_tiles.each do |tile|
        next if tile.x == @hero.x && tile.y == @hero.y

        monster = @game.monsters.alive.find_by(x: tile.x, y: tile.y)
        nearby[:monsters] << "#{monster.monster_type} at (#{tile.x}, #{tile.y})" if monster

        items = @game.items.where(x: tile.x, y: tile.y, picked_up: false)
        items.each { |item| nearby[:items] << "#{item.name} at (#{tile.x}, #{tile.y})" }

        if tile.door?
          state = tile.door_open? ? "open" : "closed"
          nearby[:doors] << "#{state} door at (#{tile.x}, #{tile.y})"
        end

        nearby[:shrines] << "shrine at (#{tile.x}, #{tile.y})" if tile.shrine?
      end

      # Also check items on hero's tile
      hero_items = @game.items.where(x: @hero.x, y: @hero.y, picked_up: false)
      hero_items.each { |item| nearby[:items] << "#{item.name} at your feet" }

      lines << "Monsters nearby: #{nearby[:monsters].join(', ')}." if nearby[:monsters].any?
      lines << "Items visible: #{nearby[:items].join(', ')}." if nearby[:items].any?
      lines << "Doors visible: #{nearby[:doors].join(', ')}." if nearby[:doors].any?
      lines << "Shrines visible: #{nearby[:shrines].join(', ')}." if nearby[:shrines].any?
      lines << "The area appears clear." if nearby.values.all?(&:empty?) && !@hero.in_combat?

      lines.join("\n")
    end

    def check_stats
      weapon_bonus = @hero.weapon&.effect_value || 0
      armor_bonus = @hero.armor&.effect_value || 0
      accessory_atk = @hero.accessory&.effect_type == "atk_bonus" ? @hero.accessory.effect_value : 0
      strength_buff = @hero.strength_buff_turns > 0 ? 3 : 0
      total_atk = @hero.base_atk + weapon_bonus + accessory_atk + strength_buff
      total_def = @hero.base_defense + armor_bonus

      lines = []
      lines << "--- Hero Stats ---"
      lines << "HP: #{@hero.hp}/#{@hero.max_hp}"
      lines << "ATK: #{total_atk} (base #{@hero.base_atk}#{weapon_bonus > 0 ? " + #{weapon_bonus} weapon" : ""}#{accessory_atk > 0 ? " + #{accessory_atk} accessory" : ""}#{strength_buff > 0 ? " + #{strength_buff} buff" : ""})"
      lines << "Defense: #{total_def} (base #{@hero.base_defense}#{armor_bonus > 0 ? " + #{armor_bonus} armor" : ""})"
      lines << "Level: #{@hero.level} | XP: #{@hero.xp}/#{@hero.xp_for_next_level}"
      lines << "Position: (#{@hero.x}, #{@hero.y})#{@hero.in_combat? ? ' [IN COMBAT]' : ''}"
      lines << "Strength buff: #{@hero.strength_buff_turns} turns remaining" if @hero.strength_buff_turns > 0

      lines << ""
      lines << "--- Equipment ---"
      lines << "Weapon: #{@hero.weapon&.name || 'none'}"
      lines << "Armor: #{@hero.armor&.name || 'none'}"
      lines << "Accessory: #{@hero.accessory&.name || 'none'}"

      lines << ""
      lines << "--- Inventory ---"
      inv = inventory_items
      if inv.any?
        inv.each { |item| lines << "- #{item.name} (#{item.item_type})" }
      else
        lines << "(empty)"
      end

      lines.join("\n")
    end

    def check_map
      lines = []
      tiles_by_pos = @game.tiles.reload.index_by { |t| [ t.x, t.y ] }
      monsters_by_pos = @game.monsters.alive.index_by { |m| [ m.x, m.y ] }
      items_by_pos = @game.items.where(picked_up: false).where.not(x: nil).group_by { |i| [ i.x, i.y ] }

      (0..15).each do |y|
        row = ""
        (0..15).each do |x|
          tile = tiles_by_pos[[ x, y ]]
          if x == @hero.x && y == @hero.y
            row += "@"
          elsif tile.nil? || tile.hidden?
            row += "?"
          elsif tile.visible?
            row += visible_char(tile, monsters_by_pos, items_by_pos, x, y)
          else # explored
            row += explored_char(tile)
          end
        end
        lines << row
      end

      lines.join("\n")
    end

    def get_game_log(last_n)
      entries = @game.game_logs.order(created_at: :desc).limit(last_n).reverse
      return "No log entries yet." if entries.empty?

      entries.map { |e| "Turn #{e.turn}: [#{e.action}] #{e.result}" }.join("\n")
    end

    private

    def describe_tile_type(tile)
      case tile.tile_type
      when "floor" then "floor"
      when "entrance" then "the dungeon entrance"
      when "exit" then "the dungeon exit"
      when "shrine" then "a healing shrine"
      when "door" then tile.door_open? ? "an open doorway" : "a closed door"
      else tile.tile_type
      end
    end

    def visible_char(tile, monsters_by_pos, items_by_pos, x, y)
      return "M" if monsters_by_pos[[ x, y ]]
      return "*" if items_by_pos[[ x, y ]]

      tile_char(tile)
    end

    def explored_char(tile)
      # Explored tiles show terrain only (lowercase for distinction)
      case tile.tile_type
      when "wall" then "#"
      when "floor" then "."
      when "door" then tile.door_open? ? "/" : "d"
      when "shrine" then "s"
      when "entrance" then "e"
      when "exit" then "x"
      else "."
      end
    end

    def tile_char(tile)
      case tile.tile_type
      when "wall" then "#"
      when "floor" then "."
      when "door" then tile.door_open? ? "/" : "D"
      when "shrine" then "S"
      when "entrance" then "E"
      when "exit" then "X"
      else "."
      end
    end

    def inventory_items
      equipped_ids = [ @hero.weapon_id, @hero.armor_id, @hero.accessory_id ].compact
      scope = @game.items.where(picked_up: true, used: false)
      scope = scope.where.not(id: equipped_ids) if equipped_ids.any?
      scope
    end
  end
end
