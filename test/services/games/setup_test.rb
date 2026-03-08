require "test_helper"

class Games::SetupTest < ActiveSupport::TestCase
  test "creates a game with in_progress status" do
    game = Games::Setup.call
    assert game.in_progress?
  end

  test "creates 256 tiles (16x16 grid)" do
    game = Games::Setup.call
    assert_equal 256, game.tiles.count
  end

  test "creates exactly 1 entrance and 1 exit" do
    game = Games::Setup.call
    assert_equal 1, game.tiles.where(tile_type: :entrance).count
    assert_equal 1, game.tiles.where(tile_type: :exit).count
  end

  test "creates 4 doors" do
    game = Games::Setup.call
    doors = game.tiles.where(tile_type: :door)
    assert_equal 4, doors.count
  end

  test "creates 3 shrines" do
    game = Games::Setup.call
    assert_equal 3, game.tiles.where(tile_type: :shrine).count
  end

  test "creates 13 monsters" do
    game = Games::Setup.call
    assert_equal 13, game.monsters.count
    assert_equal 3, game.monsters.where(monster_type: "Rat").count
    assert_equal 2, game.monsters.where(monster_type: "Skeleton").count
    assert_equal 3, game.monsters.where(monster_type: "Goblin").count
    assert_equal 2, game.monsters.where(monster_type: "Dark Knight").count
    assert_equal 1, game.monsters.where(monster_type: "Fire Elemental").count
    assert_equal 1, game.monsters.where(monster_type: "Shadow Wraith").count
    assert_equal 1, game.monsters.where(monster_type: "Dragon").count
  end

  test "all monsters start with hp > 0" do
    game = Games::Setup.call
    assert game.monsters.all? { |m| m.hp > 0 }
  end

  test "creates 15 floor items" do
    game = Games::Setup.call
    assert_equal 15, game.items.count
    assert game.items.all? { |i| i.x.present? && i.y.present? }
  end

  test "creates hero at entrance with correct base stats" do
    game = Games::Setup.call
    hero = game.hero
    assert_equal 1, hero.x
    assert_equal 14, hero.y
    assert_equal 100, hero.hp
    assert_equal 100, hero.max_hp
    assert_equal 10, hero.base_atk
    assert_equal 3, hero.base_defense
    assert_equal 1, hero.level
    assert_equal 0, hero.xp
    assert_not hero.in_combat?
  end

  test "all tiles start hidden" do
    game = Games::Setup.call
    assert game.tiles.all?(&:hidden?)
  end

  test "monsters are placed on floor tiles" do
    game = Games::Setup.call
    game.monsters.each do |monster|
      tile = game.tiles.find_by(x: monster.x, y: monster.y)
      assert tile.floor?, "Monster #{monster.monster_type} at (#{monster.x},#{monster.y}) is not on a floor tile"
    end
  end

  test "items are placed on floor tiles" do
    game = Games::Setup.call
    game.items.each do |item|
      tile = game.tiles.find_by(x: item.x, y: item.y)
      assert tile.floor?, "Item #{item.name} at (#{item.x},#{item.y}) is not on a floor tile"
    end
  end

  test "hero starts on entrance tile" do
    game = Games::Setup.call
    tile = game.tiles.find_by(x: game.hero.x, y: game.hero.y)
    assert tile.entrance?
  end

  test "monster stats match spec" do
    game = Games::Setup.call
    rat = game.monsters.find_by(monster_type: "Rat")
    assert_equal 15, rat.hp
    assert_equal 7, rat.atk
    assert_equal 1, rat.defense
    assert_equal 10, rat.xp_reward

    dragon = game.monsters.find_by(monster_type: "Dragon")
    assert_equal 150, dragon.hp
    assert_equal 35, dragon.atk
    assert_equal 12, dragon.defense
    assert_equal 200, dragon.xp_reward
  end

  test "dragon is in boss room" do
    game = Games::Setup.call
    dragon = game.monsters.find_by(monster_type: "Dragon")
    assert_equal 13, dragon.x
    assert_equal 14, dragon.y
  end
end
