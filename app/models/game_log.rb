class GameLog < ApplicationRecord
  belongs_to :game, touch: true

  validates :turn, :action, presence: true
end
