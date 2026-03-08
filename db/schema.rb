# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_03_08_165710) do
  create_table "agent_decisions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "duration_ms"
    t.text "error"
    t.integer "game_id", null: false
    t.json "game_state"
    t.json "input_messages"
    t.integer "messages_count"
    t.json "response_message"
    t.integer "sequence", null: false
    t.json "token_usage"
    t.json "tool_executions"
    t.integer "turn", null: false
    t.datetime "updated_at", null: false
    t.index ["game_id", "sequence"], name: "index_agent_decisions_on_game_id_and_sequence", unique: true
    t.index ["game_id"], name: "index_agent_decisions_on_game_id"
  end

  create_table "game_logs", force: :cascade do |t|
    t.string "action", null: false
    t.datetime "created_at", null: false
    t.integer "game_id", null: false
    t.text "result"
    t.integer "turn", null: false
    t.datetime "updated_at", null: false
    t.index ["game_id"], name: "index_game_logs_on_game_id"
  end

  create_table "games", force: :cascade do |t|
    t.boolean "agent_running", default: false
    t.datetime "created_at", null: false
    t.integer "shrine_cooldown", default: 0, null: false
    t.integer "status", default: 0, null: false
    t.integer "turn_count", default: 0, null: false
    t.datetime "updated_at", null: false
  end

  create_table "heroes", force: :cascade do |t|
    t.integer "accessory_id"
    t.integer "armor_id"
    t.integer "base_atk", default: 10, null: false
    t.integer "base_defense", default: 5, null: false
    t.datetime "created_at", null: false
    t.integer "game_id", null: false
    t.integer "hp", default: 100, null: false
    t.boolean "in_combat", default: false, null: false
    t.integer "level", default: 1, null: false
    t.integer "max_hp", default: 100, null: false
    t.integer "previous_x"
    t.integer "previous_y"
    t.integer "strength_buff_turns", default: 0, null: false
    t.datetime "updated_at", null: false
    t.integer "weapon_id"
    t.integer "x", null: false
    t.integer "xp", default: 0, null: false
    t.integer "y", null: false
    t.index ["accessory_id"], name: "index_heroes_on_accessory_id"
    t.index ["armor_id"], name: "index_heroes_on_armor_id"
    t.index ["game_id"], name: "index_heroes_on_game_id"
    t.index ["weapon_id"], name: "index_heroes_on_weapon_id"
  end

  create_table "items", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "effect_type"
    t.integer "effect_value", default: 0
    t.integer "game_id", null: false
    t.integer "item_type", null: false
    t.string "name", null: false
    t.boolean "picked_up", default: false, null: false
    t.datetime "updated_at", null: false
    t.boolean "used", default: false, null: false
    t.integer "x"
    t.integer "y"
    t.index ["game_id"], name: "index_items_on_game_id"
  end

  create_table "monsters", force: :cascade do |t|
    t.integer "atk", null: false
    t.datetime "created_at", null: false
    t.integer "defense", null: false
    t.float "drop_chance", default: 0.0
    t.string "drop_item"
    t.integer "game_id", null: false
    t.integer "hp", null: false
    t.string "monster_type", null: false
    t.datetime "updated_at", null: false
    t.integer "x", null: false
    t.integer "xp_reward", null: false
    t.integer "y", null: false
    t.index ["game_id"], name: "index_monsters_on_game_id"
  end

  create_table "tiles", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.boolean "door_open", default: false, null: false
    t.integer "game_id", null: false
    t.integer "tile_type", null: false
    t.datetime "updated_at", null: false
    t.integer "visibility", default: 0, null: false
    t.integer "x", null: false
    t.integer "y", null: false
    t.index ["game_id", "x", "y"], name: "index_tiles_on_game_id_and_x_and_y", unique: true
    t.index ["game_id"], name: "index_tiles_on_game_id"
  end

  add_foreign_key "agent_decisions", "games"
  add_foreign_key "game_logs", "games"
  add_foreign_key "heroes", "games"
  add_foreign_key "heroes", "items", column: "accessory_id"
  add_foreign_key "heroes", "items", column: "armor_id"
  add_foreign_key "heroes", "items", column: "weapon_id"
  add_foreign_key "items", "games"
  add_foreign_key "monsters", "games"
  add_foreign_key "tiles", "games"
end
