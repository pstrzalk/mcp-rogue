module Games
  class ItemService
    MAX_INVENTORY = 6

    def self.pick_up(game, item_name)
      new(game).pick_up(item_name)
    end

    def self.equip(game, item_name)
      new(game).equip(item_name)
    end

    def self.use_item(game, item_name)
      new(game).use_item(item_name)
    end

    def initialize(game)
      @game = game
      @hero = game.hero
    end

    def pick_up(item_name)
      item = @game.items.find_by(name: item_name, x: @hero.x, y: @hero.y, picked_up: false)
      return "There is no #{item_name} here to pick up." unless item

      if inventory_items.count >= MAX_INVENTORY
        return "Your inventory is full (#{MAX_INVENTORY} items max)."
      end

      item.update!(x: nil, y: nil, picked_up: true)
      result = "You pick up the #{item_name}."
      log_action("pick_up", result)
      result
    end

    def equip(item_name)
      return "You can't equip items during combat!" if @hero.in_combat?

      item = inventory_items.find_by(name: item_name)
      return "You don't have #{item_name} in your inventory." unless item
      return "#{item_name} is not equippable." unless item.weapon? || item.armor? || item.accessory?

      slot = item.item_type  # "weapon", "armor", or "accessory"
      previous = @hero.send(slot)

      old_atk = effective_atk
      old_def = effective_defense
      old_vision = vision_radius

      @hero.update!(slot => item)
      @hero.reload

      new_atk = effective_atk
      new_def = effective_defense
      new_vision = vision_radius

      result = "You equip the #{item_name}."
      if previous
        result += " You unequip the #{previous.name}."
      end
      result += stat_change_summary(old_atk, new_atk, old_def, new_def, old_vision, new_vision)

      log_action("equip", result)
      result
    end

    def use_item(item_name)
      item = inventory_items.find_by(name: item_name)
      return "You don't have #{item_name} in your inventory." unless item
      return "#{item_name} cannot be used." unless item.consumable?

      result = apply_item_effect(item)
      item.update!(used: true)

      if @hero.in_combat?
        monster = @game.monsters.alive.find_by(x: @hero.x, y: @hero.y)
        if monster
          result += Games::CombatService.new(@game).monster_counterattack(monster)
        end
      end

      log_action("use_item", result)
      result
    end

    private

    def inventory_items
      equipped_ids = [ @hero.weapon_id, @hero.armor_id, @hero.accessory_id ].compact
      scope = @game.items.where(picked_up: true, used: false)
      scope = scope.where.not(id: equipped_ids) if equipped_ids.any?
      scope
    end

    def apply_item_effect(item)
      case item.effect_type
      when "heal"
        healed = [ item.effect_value, @hero.max_hp - @hero.hp ].min
        @hero.update!(hp: @hero.hp + healed)
        "You use #{item.name} and restore #{healed} HP. (HP: #{@hero.hp}/#{@hero.max_hp})"
      when "atk_buff"
        @hero.update!(strength_buff_turns: 5)
        "You use #{item.name}. Your attacks are empowered for 5 turns!"
      else
        "You use #{item.name}."
      end
    end

    def effective_atk
      weapon_bonus = @hero.weapon&.effect_value || 0
      accessory_atk = @hero.accessory&.effect_type == "atk_bonus" ? @hero.accessory.effect_value : 0
      @hero.base_atk + weapon_bonus + accessory_atk
    end

    def effective_defense
      armor_bonus = @hero.armor&.effect_value || 0
      @hero.base_defense + armor_bonus
    end

    def vision_radius
      @hero.accessory&.effect_type == "vision_bonus" ? 4 : 3
    end

    def stat_change_summary(old_atk, new_atk, old_def, new_def, old_vision, new_vision)
      changes = []
      changes << format_change("ATK", old_atk, new_atk) if old_atk != new_atk
      changes << format_change("DEF", old_def, new_def) if old_def != new_def
      changes << format_change("Vision", old_vision, new_vision) if old_vision != new_vision
      changes.any? ? " (#{changes.join(', ')})" : ""
    end

    def format_change(label, old_val, new_val)
      diff = new_val - old_val
      sign = diff > 0 ? "+" : ""
      "#{label}: #{old_val} -> #{new_val} [#{sign}#{diff}]"
    end

    def log_action(action, result)
      @game.game_logs.create!(turn: @game.turn_count, action: action, result: result)
    end
  end
end
