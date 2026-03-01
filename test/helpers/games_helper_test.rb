require "test_helper"

class GamesHelperTest < ActionView::TestCase
  include GamesHelper

  test "monster_emoji returns correct emoji for each monster type" do
    assert_equal "🐀", monster_emoji("Rat")
    assert_equal "💀", monster_emoji("Skeleton")
    assert_equal "👺", monster_emoji("Goblin")
    assert_equal "🗡️", monster_emoji("Dark Knight")
    assert_equal "🔥", monster_emoji("Fire Elemental")
    assert_equal "👻", monster_emoji("Shadow Wraith")
    assert_equal "🐉", monster_emoji("Dragon")
  end

  test "monster_emoji returns fallback for unknown type" do
    assert_equal "👾", monster_emoji("Unknown")
  end

  test "item_emoji returns correct emoji for each item type" do
    assert_equal "⚔️", item_emoji(Item.new(item_type: :weapon))
    assert_equal "🛡️", item_emoji(Item.new(item_type: :armor))
    assert_equal "💍", item_emoji(Item.new(item_type: :accessory))
    assert_equal "🧪", item_emoji(Item.new(item_type: :consumable))
    assert_equal "🗝️", item_emoji(Item.new(item_type: :key_item))
  end

  test "tile_fill_color returns correct colors" do
    assert_equal "#2d2d2d", tile_fill_color(Tile.new(tile_type: :wall))
    assert_equal "#4a4a4a", tile_fill_color(Tile.new(tile_type: :floor))
    assert_equal "#3a5a3a", tile_fill_color(Tile.new(tile_type: :entrance))
    assert_equal "#5a3a3a", tile_fill_color(Tile.new(tile_type: :exit))
    assert_equal "#3a3a5a", tile_fill_color(Tile.new(tile_type: :shrine))
  end

  test "tile_fill_color for door depends on open state" do
    assert_equal "#6b5b3a", tile_fill_color(Tile.new(tile_type: :door, door_open: false))
    assert_equal "#4a4a4a", tile_fill_color(Tile.new(tile_type: :door, door_open: true))
  end

  test "tile_emoji returns emoji for special tiles" do
    assert_equal "🚪", tile_emoji(Tile.new(tile_type: :door, door_open: false))
    assert_nil tile_emoji(Tile.new(tile_type: :door, door_open: true))
    assert_equal "🏚️", tile_emoji(Tile.new(tile_type: :entrance))
    assert_equal "🏁", tile_emoji(Tile.new(tile_type: :exit))
    assert_equal "⛩️", tile_emoji(Tile.new(tile_type: :shrine))
    assert_nil tile_emoji(Tile.new(tile_type: :floor))
    assert_nil tile_emoji(Tile.new(tile_type: :wall))
  end

  test "hp_bar_percentage calculates correctly" do
    hero = Hero.new(hp: 75, max_hp: 100)
    assert_equal 75, hp_bar_percentage(hero)

    hero = Hero.new(hp: 100, max_hp: 100)
    assert_equal 100, hp_bar_percentage(hero)

    hero = Hero.new(hp: 0, max_hp: 100)
    assert_equal 0, hp_bar_percentage(hero)
  end

  test "hp_bar_percentage handles zero max_hp" do
    hero = Hero.new(hp: 0, max_hp: 0)
    assert_equal 0, hp_bar_percentage(hero)
  end

  test "hp_bar_color returns correct class based on percentage" do
    assert_equal "bg-green-500", hp_bar_color(Hero.new(hp: 80, max_hp: 100))
    assert_equal "bg-yellow-500", hp_bar_color(Hero.new(hp: 50, max_hp: 100))
    assert_equal "bg-red-500", hp_bar_color(Hero.new(hp: 20, max_hp: 100))
  end
end
