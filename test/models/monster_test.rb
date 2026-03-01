require "test_helper"

class MonsterTest < ActiveSupport::TestCase
  setup do
    @game = Game.create!
  end

  test "validates required fields" do
    monster = Monster.new(game: @game)
    assert_not monster.valid?
    assert_includes monster.errors[:monster_type], "can't be blank"
    assert_includes monster.errors[:hp], "can't be blank"
    assert_includes monster.errors[:atk], "can't be blank"
    assert_includes monster.errors[:defense], "can't be blank"
    assert_includes monster.errors[:xp_reward], "can't be blank"
    assert_includes monster.errors[:x], "can't be blank"
    assert_includes monster.errors[:y], "can't be blank"
  end

  test "alive scope returns monsters with hp > 0" do
    alive_monster = @game.monsters.create!(x: 0, y: 0, monster_type: "Rat", hp: 15, atk: 4, defense: 1, xp_reward: 10)
    dead_monster = @game.monsters.create!(x: 1, y: 1, monster_type: "Rat", hp: 0, atk: 4, defense: 1, xp_reward: 10)

    alive = @game.monsters.alive
    assert_includes alive, alive_monster
    assert_not_includes alive, dead_monster
  end
end
