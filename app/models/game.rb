class Game < ApplicationRecord
  has_one :hero, dependent: :destroy
  has_many :tiles, dependent: :destroy
  has_many :monsters, dependent: :destroy
  has_many :items, dependent: :destroy
  has_many :game_logs, dependent: :destroy
  has_many :agent_decisions, dependent: :destroy

  enum :status, { in_progress: 0, won: 1, lost: 2 }

  after_update_commit :broadcast_game_update

  private

  def broadcast_game_update
    return unless hero.present?

    broadcast_replace_to(
      self,
      target: "game_board",
      partial: "games/board",
      locals: { game: self }
    )

    broadcast_replace_to(
      self,
      target: "game_stats",
      partial: "games/stats",
      locals: { game: self }
    )

    broadcast_replace_to(
      self,
      target: "game_log",
      partial: "games/game_log",
      locals: { game: self }
    )

    broadcast_replace_to(
      self,
      target: "game_header",
      partial: "games/header",
      locals: { game: self }
    )

    broadcast_replace_to(
      self,
      target: "game_over",
      partial: "games/game_over_overlay",
      locals: { game: self }
    )
  end
end
