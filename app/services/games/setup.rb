module Games
  class Setup
    MAP = <<~MAP.freeze
      ################
      #....5#....6...#
      #.g...#.8......#
      #2....#..k.....#
      #...g.D........#
      #4....#.f......#
      #..g..#...S....#
      ###D###......7.#
      #.S..3#.....k..#
      #.s...#...9...w#
      #...s2#........#
      #r....##D####D##
      #2...r#..8#.S..#
      #..r1.#80.#....#
      #E....#!..#..BX#
      ################
    MAP

    TILE_CHARS = {
      "#" => :wall, "." => :floor, "E" => :entrance,
      "X" => :exit, "S" => :shrine, "D" => :door
    }.freeze

    MONSTER_CHARS = {
      "r" => { monster_type: "Rat", hp: 15, atk: 7, defense: 1, xp_reward: 10 },
      "s" => { monster_type: "Skeleton", hp: 30, atk: 12, defense: 3, xp_reward: 25,
               drop_item: "Leather Armor", drop_chance: 0.5 },
      "g" => { monster_type: "Goblin", hp: 25, atk: 14, defense: 4, xp_reward: 30,
               drop_item: "Health Potion", drop_chance: 0.4 },
      "k" => { monster_type: "Dark Knight", hp: 50, atk: 20, defense: 8, xp_reward: 60 },
      "f" => { monster_type: "Fire Elemental", hp: 40, atk: 22, defense: 5, xp_reward: 50,
               drop_item: "Fire Scroll", drop_chance: 1.0 },
      "w" => { monster_type: "Shadow Wraith", hp: 45, atk: 18, defense: 10, xp_reward: 55,
               drop_item: "Shadow Rune", drop_chance: 1.0 },
      "B" => { monster_type: "Dragon", hp: 150, atk: 35, defense: 12, xp_reward: 200 }
    }.freeze

    ITEM_CHARS = {
      "1" => { name: "Rusty Sword", item_type: :weapon, effect_type: "atk_bonus", effect_value: 3 },
      "2" => { name: "Health Potion", item_type: :consumable, effect_type: "heal", effect_value: 30 },
      "3" => { name: "Iron Key", item_type: :key_item },
      "4" => { name: "Crystal Key", item_type: :key_item },
      "5" => { name: "Amulet of Sight", item_type: :accessory, effect_type: "vision_bonus", effect_value: 1 },
      "6" => { name: "Steel Blade", item_type: :weapon, effect_type: "atk_bonus", effect_value: 8 },
      "7" => { name: "Chain Mail", item_type: :armor, effect_type: "defense_bonus", effect_value: 7 },
      "8" => { name: "Greater Health Potion", item_type: :consumable, effect_type: "heal", effect_value: 60 },
      "9" => { name: "Strength Elixir", item_type: :consumable, effect_type: "atk_buff", effect_value: 3 },
      "0" => { name: "Flame Sword", item_type: :weapon, effect_type: "atk_bonus", effect_value: 12 },
      "!" => { name: "Ring of Strength", item_type: :accessory, effect_type: "atk_bonus", effect_value: 5 }
    }.freeze

    def self.call
      new.call
    end

    def call
      game = ::Game.create!(status: :in_progress, turn_count: 0, shrine_cooldown: 0)
      parse_map(game)
      create_hero(game)
      game
    end

    private

    def parse_map(game)
      MAP.strip.lines.each_with_index do |line, y|
        line.strip.chars.each_with_index do |char, x|
          if TILE_CHARS[char]
            game.tiles.create!(x: x, y: y, tile_type: TILE_CHARS[char], visibility: :hidden)
          elsif MONSTER_CHARS[char]
            game.tiles.create!(x: x, y: y, tile_type: :floor, visibility: :hidden)
            game.monsters.create!(MONSTER_CHARS[char].merge(x: x, y: y))
          elsif ITEM_CHARS[char]
            game.tiles.create!(x: x, y: y, tile_type: :floor, visibility: :hidden)
            game.items.create!(ITEM_CHARS[char].merge(x: x, y: y))
          end
        end
      end
    end

    def create_hero(game)
      game.create_hero!(x: 1, y: 14, hp: 100, max_hp: 100, base_atk: 10, base_defense: 3, level: 1, xp: 0)
    end
  end
end
