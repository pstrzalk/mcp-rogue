require "test_helper"

class HeroTest < ActiveSupport::TestCase
  setup do
    @game = Game.create!
  end

  test "belongs to game" do
    hero = @game.create_hero!(x: 0, y: 0)
    assert_equal @game, hero.game
  end

  test "validates presence of required fields" do
    hero = Hero.new(game: @game)
    assert_not hero.valid?
    assert_includes hero.errors[:x], "can't be blank"
    assert_includes hero.errors[:y], "can't be blank"
  end

  test "optional equipment associations" do
    hero = @game.create_hero!(x: 0, y: 0)
    assert_nil hero.weapon
    assert_nil hero.armor
    assert_nil hero.accessory
  end

  test "equipment references Item" do
    hero = @game.create_hero!(x: 0, y: 0)
    sword = @game.items.create!(name: "Sword", item_type: :weapon)
    hero.update!(weapon: sword)
    assert_equal sword, hero.reload.weapon
  end

  test "default stats" do
    hero = @game.create_hero!(x: 1, y: 14)
    assert_equal 100, hero.hp
    assert_equal 100, hero.max_hp
    assert_equal 10, hero.base_atk
    assert_equal 5, hero.base_defense
    assert_equal 1, hero.level
    assert_equal 0, hero.xp
    assert_not hero.in_combat?
    assert_equal 0, hero.strength_buff_turns
  end
end
