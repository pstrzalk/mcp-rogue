require "test_helper"

class Games::StateQueryTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    @hero = @game.hero
    Games::FogService.call(@game)
  end

  # --- look_around ---

  test "look_around returns hero position" do
    result = Games::StateQuery.look_around(@game)
    assert_includes result, "(#{@hero.x}, #{@hero.y})"
  end

  test "look_around mentions visible monsters" do
    # Place hero near a rat
    rat = @game.monsters.find_by(monster_type: "Rat")
    @hero.update!(x: rat.x, y: rat.y - 1)
    Games::FogService.call(@game)

    result = Games::StateQuery.look_around(@game)
    assert_includes result, "Rat"
  end

  test "look_around mentions items on floor" do
    # Place hero on a tile with an item
    sword = @game.items.find_by(name: "Rusty Sword")
    @hero.update!(x: sword.x, y: sword.y)
    Games::FogService.call(@game)

    result = Games::StateQuery.look_around(@game)
    assert_includes result, "Rusty Sword"
  end

  test "look_around shows combat status" do
    rat = @game.monsters.find_by(monster_type: "Rat")
    @hero.update!(x: rat.x, y: rat.y, in_combat: true)

    result = Games::StateQuery.look_around(@game)
    assert_includes result, "IN COMBAT"
    assert_includes result, "Rat"
  end

  # --- check_stats ---

  test "check_stats shows correct base values" do
    result = Games::StateQuery.check_stats(@game)
    assert_includes result, "HP: 100/100"
    assert_includes result, "Level: 1"
  end

  test "check_stats shows equipment bonuses" do
    sword = @game.items.find_by(name: "Rusty Sword")
    sword.update!(picked_up: true, x: nil, y: nil)
    @hero.update!(weapon: sword)

    result = Games::StateQuery.check_stats(@game)
    assert_includes result, "13"  # 10 base + 3 weapon
    assert_includes result, "Rusty Sword"
  end

  test "check_stats lists inventory" do
    potion = @game.items.where(name: "Health Potion").first
    potion.update!(picked_up: true, x: nil, y: nil)

    result = Games::StateQuery.check_stats(@game)
    assert_includes result, "Health Potion"
    assert_includes result, "consumable"
  end

  test "check_stats shows empty inventory" do
    result = Games::StateQuery.check_stats(@game)
    assert_includes result, "(empty)"
  end

  # --- check_map ---

  test "check_map shows hero position as @" do
    result = Games::StateQuery.check_map(@game)
    lines = result.split("\n")
    assert_equal "@", lines[@hero.y][@hero.x]
  end

  test "check_map shows ? for hidden tiles" do
    result = Games::StateQuery.check_map(@game)
    # Far corner should be hidden
    lines = result.split("\n")
    assert_equal "?", lines[1][14]
  end

  test "check_map distinguishes explored vs visible" do
    # First reveal tiles near hero at (1,14)
    Games::FogService.call(@game)

    # Verify a nearby tile is visible
    nearby_tile = @game.tiles.find_by(x: 2, y: 14)
    assert nearby_tile.reload.visible?

    # Move hero away so that tile becomes explored
    @hero.update!(x: 5, y: 10)
    Games::FogService.call(@game)

    nearby_tile.reload
    assert nearby_tile.explored?, "Tile should be explored after hero moves away"

    result = Games::StateQuery.check_map(@game)
    lines = result.split("\n")

    # Floor tile at (2,14) should now show as explored '.'
    assert_equal ".", lines[14][2]

    # Hero's current position should be @
    assert_equal "@", lines[10][5]
  end

  # --- get_game_log ---

  test "get_game_log returns formatted entries" do
    @game.game_logs.create!(turn: 1, action: "move_north", result: "You move north.")
    @game.game_logs.create!(turn: 2, action: "attack", result: "You attack!")

    result = Games::StateQuery.get_game_log(@game, last_n: 10)
    assert_includes result, "Turn 1: [move_north]"
    assert_includes result, "Turn 2: [attack]"
  end

  test "get_game_log respects last_n parameter" do
    3.times do |i|
      @game.game_logs.create!(turn: i + 1, action: "move", result: "Move #{i + 1}")
    end

    result = Games::StateQuery.get_game_log(@game, last_n: 2)
    assert_not_includes result, "Turn 1:"
    assert_includes result, "Turn 2:"
    assert_includes result, "Turn 3:"
  end

  test "get_game_log with no entries" do
    result = Games::StateQuery.get_game_log(@game, last_n: 10)
    assert_includes result, "No log entries"
  end
end
