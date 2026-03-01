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

  def hp_bar_percentage(hero)
    return 0 if hero.max_hp.zero?
    (hero.hp.to_f / hero.max_hp * 100).round
  end

  def hp_bar_color(hero)
    pct = hp_bar_percentage(hero)
    if pct > 60 then "bg-green-500"
    elsif pct > 30 then "bg-yellow-500"
    else "bg-red-500"
    end
  end
end
