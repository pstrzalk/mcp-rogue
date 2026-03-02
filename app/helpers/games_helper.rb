module GamesHelper
  MONSTER_EMOJIS = {
    "Rat" => "🐀",
    "Skeleton" => "💀",
    "Goblin" => "👺",
    "Dark Knight" => "🗡️",
    "Fire Elemental" => "🔥",
    "Shadow Wraith" => "👻",
    "Dragon" => "🐉"
  }.freeze

  def monster_emoji(monster_type)
    MONSTER_EMOJIS[monster_type] || "👾"
  end

  def item_emoji(item)
    case item.item_type
    when "weapon" then "⚔️"
    when "armor" then "🛡️"
    when "accessory" then "💍"
    when "consumable" then "🧪"
    when "key_item" then "🗝️"
    else "📦"
    end
  end

  def tile_fill_color(tile)
    case tile.tile_type
    when "wall" then "#2d2d2d"
    when "floor" then "#4a4a4a"
    when "door" then tile.door_open? ? "#4a4a4a" : "#6b5b3a"
    when "entrance" then "#3a5a3a"
    when "exit" then "#5a3a3a"
    when "shrine" then "#3a3a5a"
    else "#4a4a4a"
    end
  end

  def tile_emoji(tile)
    case tile.tile_type
    when "door" then tile.door_open? ? nil : "🚪"
    when "entrance" then "🏚️"
    when "exit" then "🏁"
    when "shrine" then "⛩️"
    end
  end

  def last_action_name(game)
    game.game_logs.order(created_at: :desc).pick(:action) || ""
  end

  def last_damage_dealt(game)
    last_log = game.game_logs
      .where(action: "attack", turn: game.turn_count)
      .order(created_at: :desc).first
    return 0 unless last_log&.result
    match = last_log.result.match(/strike .+ for (\d+) damage/i)
    match ? match[1].to_i : 0
  end

  def last_damage_received(game)
    last_log = game.game_logs
      .where(action: %w[attack flee use_item], turn: game.turn_count)
      .order(created_at: :desc).first
    return 0 unless last_log&.result
    match = last_log.result.match(/hits you for (\d+) damage/i)
    match ? match[1].to_i : 0
  end

  def hp_bar_percentage(hero)
    return 0 if hero.max_hp.zero?
    (hero.hp.to_f / hero.max_hp * 100).round
  end

  def game_log_action_color(action)
    case action
    when "attack", "flee"
      "text-red-400"
    when /^move_/
      "text-blue-400"
    when "pick_up", "equip", "use_item"
      "text-green-400"
    when "open_door"
      "text-yellow-400"
    when "use_shrine"
      "text-purple-400"
    else
      "text-yellow-400"
    end
  end

  def game_log_entry_classes(entry)
    base = "text-gray-300"
    if entry.result&.include?("defeated") || entry.result&.include?("killed")
      "#{base} text-red-300"
    elsif entry.result&.include?("Level up")
      "#{base} text-yellow-200 font-bold"
    else
      base
    end
  end

  def hp_bar_color(hero)
    pct = hp_bar_percentage(hero)
    if pct > 60 then "bg-green-500"
    elsif pct > 30 then "bg-yellow-500"
    else "bg-red-500"
    end
  end

  def xp_bar_percentage(hero)
    xp_in_level = hero.xp % 50
    (xp_in_level.to_f / 50 * 100).round
  end
end
