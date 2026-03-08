class AgentDecision < ApplicationRecord
  belongs_to :game

  validates :sequence, :turn, presence: true
  validates :sequence, uniqueness: { scope: :game_id }
end
