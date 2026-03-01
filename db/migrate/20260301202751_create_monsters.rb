class CreateMonsters < ActiveRecord::Migration[8.1]
  def change
    create_table :monsters do |t|
      t.references :game, null: false, foreign_key: true
      t.integer :x, null: false
      t.integer :y, null: false
      t.string :monster_type, null: false
      t.integer :hp, null: false
      t.integer :atk, null: false
      t.integer :defense, null: false
      t.integer :xp_reward, null: false
      t.string :drop_item
      t.float :drop_chance, default: 0.0

      t.timestamps
    end
  end
end
