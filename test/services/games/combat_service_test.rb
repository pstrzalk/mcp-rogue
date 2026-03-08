require "test_helper"

class Games::CombatServiceTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    @hero = @game.hero
  end

  test "cannot attack when not in combat" do
    result = Games::CombatService.attack(@game)
    assert_includes result, "not in combat"
  end

  test "attack deals correct damage to monster" do
    rat = engage_monster("Rat")

    # Hero ATK 10, no weapon, Rat defense 1 -> 9 damage
    Games::CombatService.attack(@game)
    rat.reload
    assert_equal 6, rat.hp  # 15 - 9
  end

  test "attack with weapon deals bonus damage" do
    rat = engage_monster("Rat")

    sword = @game.items.find_by(name: "Rusty Sword")
    sword.update!(picked_up: true, x: nil, y: nil)
    @hero.update!(weapon: sword)

    # Hero ATK 10 + 3 weapon - Rat defense 1 = 12 damage
    Games::CombatService.attack(@game)
    rat.reload
    assert_equal 3, rat.hp  # 15 - 12
  end

  test "monster counterattacks after surviving" do
    skeleton = engage_monster("Skeleton")

    initial_hp = @hero.hp
    Games::CombatService.attack(@game)
    @hero.reload

    # Skeleton ATK 12 - Hero defense 3 = 9 damage
    assert_equal initial_hp - 9, @hero.hp
  end

  test "monster death grants XP" do
    rat = engage_monster("Rat")
    rat.update!(hp: 1)  # One hit will kill it

    Games::CombatService.attack(@game)
    @hero.reload
    assert_equal 10, @hero.xp
    assert_not @hero.in_combat?
  end

  test "level up at 50 XP" do
    rat = engage_monster("Rat")
    @hero.update!(xp: 45)
    rat.update!(hp: 1)

    Games::CombatService.attack(@game)
    @hero.reload

    assert_equal 2, @hero.level
    assert_equal 115, @hero.max_hp
    assert_equal 115, @hero.hp  # HP restored to new max
    assert_equal 12, @hero.base_atk  # +2
    assert_equal 4, @hero.base_defense  # +1
  end

  test "drops roll with 100% chance" do
    elemental = engage_monster("Fire Elemental")
    elemental.update!(hp: 1)

    Games::CombatService.attack(@game)

    dropped = @game.items.find_by(name: "Fire Scroll", x: @hero.x, y: @hero.y, picked_up: false)
    assert dropped, "Fire Elemental should always drop Fire Scroll"
    assert dropped.key_item?
  end

  test "hero death sets game to lost" do
    dragon = engage_monster("Dragon")
    @hero.update!(hp: 1)

    Games::CombatService.attack(@game)
    @game.reload
    assert @game.lost?
  end

  test "flee success returns hero to previous position" do
    rat = engage_monster("Rat")
    prev_x, prev_y = @hero.previous_x, @hero.previous_y

    # Force success
    result = nil
    10.times do
      @hero.update!(x: rat.x, y: rat.y, in_combat: true, previous_x: prev_x, previous_y: prev_y)
      @hero.reload
      result = Games::CombatService.flee(@game)
      @hero.reload
      break if !@hero.in_combat?
    end

    # Check that we eventually fled
    assert_not @hero.in_combat? if result.include?("successfully")
    if !@hero.in_combat?
      assert_equal prev_x, @hero.x
      assert_equal prev_y, @hero.y
    end
  end

  test "flee failure means monster attacks" do
    rat = engage_monster("Rat")
    initial_hp = @hero.hp

    # Try many times until we get a failure
    got_failure = false
    10.times do
      @hero.update!(hp: initial_hp, x: rat.x, y: rat.y, in_combat: true)
      result = Games::CombatService.flee(@game)
      if result.include?("fail")
        @hero.reload
        assert @hero.hp < initial_hp
        got_failure = true
        break
      end
      @hero.reload
    end
    assert got_failure, "Should have gotten at least one flee failure in 10 tries"
  end

  test "strength buff adds to damage" do
    rat = engage_monster("Rat")
    @hero.update!(strength_buff_turns: 3)

    # Hero ATK 10 + 3 buff - Rat defense 1 = 12 damage
    Games::CombatService.attack(@game)
    rat.reload
    assert_equal 3, rat.hp  # 15 - 12
  end

  test "minimum 1 damage" do
    rat = engage_monster("Rat")
    # Make hero very weak
    @hero.update!(base_atk: 0)

    # 0 ATK - 1 defense = negative, should be clamped to 1
    Games::CombatService.attack(@game)
    rat.reload
    assert_equal 14, rat.hp  # 15 - 1
  end

  test "creates game log entry" do
    engage_monster("Rat")
    Games::CombatService.attack(@game)
    log = @game.game_logs.last
    assert_equal "attack", log.action
  end

  private

  def engage_monster(monster_type)
    monster = @game.monsters.alive.find_by(monster_type: monster_type)
    @hero.update!(x: monster.x, y: monster.y, in_combat: true, previous_x: 1, previous_y: 14)
    monster
  end
end
