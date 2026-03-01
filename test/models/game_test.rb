require "test_helper"

class GameTest < ActiveSupport::TestCase
  test "default status is in_progress" do
    game = Game.create!
    assert game.in_progress?
  end

  test "status enum includes won and lost" do
    game = Game.create!
    game.won!
    assert game.won?
    game.lost!
    assert game.lost?
  end

  test "has_one hero association" do
    game = Game.create!
    hero = game.create_hero!(x: 0, y: 0)
    assert_equal hero, game.hero
  end

  test "has_many tiles association" do
    game = Game.create!
    game.tiles.create!(x: 0, y: 0, tile_type: :floor)
    assert_equal 1, game.tiles.count
  end

  test "has_many monsters association" do
    game = Game.create!
    game.monsters.create!(x: 0, y: 0, monster_type: "Rat", hp: 15, atk: 4, defense: 1, xp_reward: 10)
    assert_equal 1, game.monsters.count
  end

  test "has_many items association" do
    game = Game.create!
    game.items.create!(name: "Sword", item_type: :weapon, x: 0, y: 0)
    assert_equal 1, game.items.count
  end

  test "has_many game_logs association" do
    game = Game.create!
    game.game_logs.create!(turn: 1, action: "move")
    assert_equal 1, game.game_logs.count
  end

  test "destroying game cascades to children" do
    game = Game.create!
    game.create_hero!(x: 0, y: 0)
    game.tiles.create!(x: 0, y: 0, tile_type: :floor)
    game.monsters.create!(x: 1, y: 1, monster_type: "Rat", hp: 15, atk: 4, defense: 1, xp_reward: 10)
    game.items.create!(name: "Sword", item_type: :weapon, x: 2, y: 2)
    game.game_logs.create!(turn: 1, action: "move")

    game.destroy!

    assert_equal 0, Hero.count
    assert_equal 0, Tile.count
    assert_equal 0, Monster.count
    assert_equal 0, Item.count
    assert_equal 0, GameLog.count
  end
end
