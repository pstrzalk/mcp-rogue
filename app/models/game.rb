class Game < ApplicationRecord
  has_one :hero, dependent: :destroy
  has_many :tiles, dependent: :destroy
  has_many :monsters, dependent: :destroy
  has_many :items, dependent: :destroy
  has_many :game_logs, dependent: :destroy

  enum :status, { in_progress: 0, won: 1, lost: 2 }
end
