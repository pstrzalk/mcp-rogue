class Hero < ApplicationRecord
  belongs_to :game, touch: true
  belongs_to :weapon, class_name: "Item", optional: true
  belongs_to :armor, class_name: "Item", optional: true
  belongs_to :accessory, class_name: "Item", optional: true

  validates :x, :y, :hp, :max_hp, :base_atk, :base_defense, :level, presence: true
end
