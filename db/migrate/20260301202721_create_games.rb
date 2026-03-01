class CreateGames < ActiveRecord::Migration[8.1]
  def change
    create_table :games do |t|
      t.integer :status, default: 0, null: false
      t.integer :turn_count, default: 0, null: false
      t.integer :shrine_cooldown, default: 0, null: false

      t.timestamps
    end
  end
end
