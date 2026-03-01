class Item < ApplicationRecord
  belongs_to :game, touch: true

  enum :item_type, { weapon: 0, armor: 1, accessory: 2, consumable: 3, key_item: 4 }

  validates :name, presence: true
end
