class AddAgentRunningToGames < ActiveRecord::Migration[8.1]
  def change
    add_column :games, :agent_running, :boolean, default: false
  end
end
