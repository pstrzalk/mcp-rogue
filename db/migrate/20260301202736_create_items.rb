class CreateItems < ActiveRecord::Migration[8.1]
  def change
    create_table :items do |t|
      t.references :game, null: false, foreign_key: true
      t.string :name, null: false
      t.integer :item_type, null: false
      t.string :effect_type
      t.integer :effect_value, default: 0
      t.integer :x
      t.integer :y
      t.boolean :picked_up, default: false, null: false
      t.boolean :used, default: false, null: false

      t.timestamps
    end
  end
end
