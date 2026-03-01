class Monster < ApplicationRecord
  belongs_to :game, touch: true

  validates :monster_type, :hp, :atk, :defense, :xp_reward, presence: true
  validates :x, :y, presence: true

  scope :alive, -> { where(hp: 1..) }
end
