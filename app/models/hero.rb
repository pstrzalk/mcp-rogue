class Hero < ApplicationRecord
  belongs_to :game, touch: true
  belongs_to :weapon, class_name: "Item", optional: true
  belongs_to :armor, class_name: "Item", optional: true
  belongs_to :accessory, class_name: "Item", optional: true

  validates :x, :y, :hp, :max_hp, :base_atk, :base_defense, :level, presence: true

  # Cumulative XP needed to reach a given level.
  # Per-level gaps increase: 50, 100, 150, 200...
  # Formula: level * (level - 1) * 25
  # Level 1: 0, Level 2: 50, Level 3: 150, Level 4: 300, Level 5: 500...
  def self.xp_for_level(level)
    level * (level - 1) * 25
  end

  def xp_for_next_level
    self.class.xp_for_level(level + 1)
  end

  def xp_for_current_level
    self.class.xp_for_level(level)
  end
end
