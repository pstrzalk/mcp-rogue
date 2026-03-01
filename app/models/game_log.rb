class GameLog < ApplicationRecord
  belongs_to :game

  validates :turn, :action, presence: true
end
