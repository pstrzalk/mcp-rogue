class CreateTiles < ActiveRecord::Migration[8.1]
  def change
    create_table :tiles do |t|
      t.references :game, null: false, foreign_key: true
      t.integer :x, null: false
      t.integer :y, null: false
      t.integer :tile_type, null: false
      t.integer :visibility, default: 0, null: false
      t.boolean :door_open, default: false, null: false

      t.timestamps
    end

    add_index :tiles, [ :game_id, :x, :y ], unique: true
  end
end
