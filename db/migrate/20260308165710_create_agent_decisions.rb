class CreateAgentDecisions < ActiveRecord::Migration[8.1]
  def change
    create_table :agent_decisions do |t|
      t.references :game, null: false, foreign_key: true
      t.integer :sequence, null: false
      t.integer :turn, null: false
      t.json :input_messages
      t.json :response_message
      t.json :tool_executions
      t.json :token_usage
      t.json :game_state
      t.integer :messages_count
      t.integer :duration_ms
      t.text :error
      t.timestamps
    end

    add_index :agent_decisions, [:game_id, :sequence], unique: true
  end
end
