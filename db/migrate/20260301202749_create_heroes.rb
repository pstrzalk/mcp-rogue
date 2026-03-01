class CreateHeroes < ActiveRecord::Migration[8.1]
  def change
    create_table :heroes do |t|
      t.references :game, null: false, foreign_key: true
      t.integer :x, null: false
      t.integer :y, null: false
      t.integer :hp, null: false, default: 100
      t.integer :max_hp, null: false, default: 100
      t.integer :base_atk, null: false, default: 10
      t.integer :base_defense, null: false, default: 5
      t.integer :level, null: false, default: 1
      t.integer :xp, null: false, default: 0
      t.references :weapon, foreign_key: { to_table: :items }
      t.references :armor, foreign_key: { to_table: :items }
      t.references :accessory, foreign_key: { to_table: :items }
      t.boolean :in_combat, default: false, null: false
      t.integer :previous_x
      t.integer :previous_y
      t.integer :strength_buff_turns, default: 0, null: false

      t.timestamps
    end
  end
end
