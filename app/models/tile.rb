class Tile < ApplicationRecord
  belongs_to :game, touch: true

  enum :tile_type, { floor: 0, wall: 1, door: 2, entrance: 3, exit: 4, shrine: 5 }
  enum :visibility, { hidden: 0, explored: 1, visible: 2 }

  validates :x, :y, presence: true
end
