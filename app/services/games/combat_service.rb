module Games
  class CombatService
    DROP_ATTRIBUTES = {
      "Leather Armor" => { item_type: :armor, effect_type: "defense_bonus", effect_value: 3 },
      "Health Potion" => { item_type: :consumable, effect_type: "heal", effect_value: 30 },
      "Fire Scroll" => { item_type: :key_item },
      "Shadow Rune" => { item_type: :key_item }
    }.freeze

    def self.attack(game)
      new(game).attack
    end

    def self.flee(game)
      new(game).flee
    end

    def initialize(game)
      @game = game
      @hero = game.hero
    end

    def attack
      return "You are not in combat!" unless @hero.in_combat?

      monster = find_current_monster
      return "No monster here to fight!" unless monster

      result = ""

      # Hero attacks monster
      hero_damage = calculate_hero_damage(monster)
      monster.hp -= hero_damage
      monster.save!
      result += "You strike the #{monster.monster_type} for #{hero_damage} damage!"

      if monster.hp <= 0
        result += " The #{monster.monster_type} is defeated!"
        result += resolve_monster_death(monster)
        log_action("attack", result)
        return result
      end

      # Monster counterattacks
      result += monster_counterattack(monster)
      log_action("attack", result)
      result
    end

    def flee
      return "You are not in combat!" unless @hero.in_combat?

      monster = find_current_monster

      if rand < 0.5
        @hero.update!(in_combat: false, x: @hero.previous_x, y: @hero.previous_y)
        result = "You successfully flee from the #{monster.monster_type}!"
        log_action("flee", result)
        result
      else
        result = "You fail to flee!"
        result += monster_counterattack(monster)
        log_action("flee", result)
        result
      end
    end

    def monster_counterattack(monster)
      monster_damage = calculate_monster_damage(monster)
      @hero.hp -= monster_damage
      @hero.save!

      result = " The #{monster.monster_type} hits you for #{monster_damage} damage! (HP: #{@hero.hp}/#{@hero.max_hp})"

      if @hero.hp <= 0
        @game.lost!
        result += " You have been slain..."
      end

      result
    end

    private

    def find_current_monster
      @game.monsters.alive.find_by(x: @hero.x, y: @hero.y)
    end

    def calculate_hero_damage(monster)
      weapon_bonus = @hero.weapon&.effect_value || 0
      strength_buff = @hero.strength_buff_turns > 0 ? 3 : 0
      accessory_atk = @hero.accessory&.effect_type == "atk_bonus" ? @hero.accessory.effect_value : 0
      damage = @hero.base_atk + weapon_bonus + strength_buff + accessory_atk - monster.defense
      randomize([ damage, 1 ].max)
    end

    def calculate_monster_damage(monster)
      armor_bonus = @hero.armor&.effect_value || 0
      damage = monster.atk - @hero.base_defense - armor_bonus
      randomize([ damage, 1 ].max)
    end

    def randomize(value)
      variance = (value * 0.1).ceil
      value + rand(-variance..variance)
    end

    def resolve_monster_death(monster)
      result = ""
      @hero.update!(in_combat: false)

      # Grant XP and check level up
      @hero.xp += monster.xp_reward
      result += " You gain #{monster.xp_reward} XP!"

      while @hero.xp >= @hero.xp_for_next_level
        @hero.level += 1
        @hero.max_hp += 15
        @hero.hp = @hero.max_hp
        @hero.base_atk += 2
        @hero.base_defense += 1
        result += " Level up! You are now level #{@hero.level}!"
      end
      @hero.save!

      # Roll drops
      if monster.drop_item.present? && rand < monster.drop_chance
        attrs = DROP_ATTRIBUTES[monster.drop_item] || {}
        @game.items.create!(
          name: monster.drop_item,
          x: @hero.x,
          y: @hero.y,
          **attrs
        )
        result += " The #{monster.monster_type} dropped: #{monster.drop_item}!"
      end

      result
    end

    def log_action(action, result)
      @game.game_logs.create!(turn: @game.turn_count, action: action, result: result)
    end
  end
end
