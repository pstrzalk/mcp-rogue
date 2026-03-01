require "test_helper"

class Games::MoveServiceTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    @hero = @game.hero
    # Hero starts at (1, 14) on entrance tile
  end

  test "move north updates hero position" do
    result = Games::MoveService.call(@game, "north")
    @hero.reload
    assert_equal 1, @hero.x
    assert_equal 13, @hero.y
    assert_includes result, "north"
  end

  test "move east updates hero position" do
    result = Games::MoveService.call(@game, "east")
    @hero.reload
    assert_equal 2, @hero.x
    assert_equal 14, @hero.y
    assert_includes result, "east"
  end

  test "cannot move into wall" do
    # Move hero to (1,14), wall is at (0,14)
    result = Games::MoveService.call(@game, "west")
    @hero.reload
    assert_equal 1, @hero.x
    assert_equal 14, @hero.y
    assert_includes result, "wall"
  end

  test "cannot move into closed door" do
    # Door at (3,7). Place hero adjacent at (3,8)
    @hero.update!(x: 3, y: 8)
    result = Games::MoveService.call(@game, "north")
    @hero.reload
    assert_equal 3, @hero.x
    assert_equal 8, @hero.y
    assert_includes result, "door"
  end

  test "can move into open door" do
    @hero.update!(x: 3, y: 8)
    door = @game.tiles.find_by(x: 3, y: 7)
    door.update!(door_open: true)

    Games::MoveService.call(@game, "north")
    @hero.reload
    assert_equal 3, @hero.x
    assert_equal 7, @hero.y
  end

  test "cannot move while in combat" do
    @hero.update!(in_combat: true)
    result = Games::MoveService.call(@game, "north")
    assert_includes result, "can't move"
    @hero.reload
    assert_equal 14, @hero.y
  end

  test "moving onto monster triggers combat" do
    # Rat at (1,11) per map. Hero needs to get there.
    @hero.update!(x: 1, y: 12)
    Games::MoveService.call(@game, "north")
    @hero.reload
    assert @hero.in_combat?
    assert_equal 1, @hero.previous_x
    assert_equal 12, @hero.previous_y
  end

  test "turn count increments on move" do
    assert_equal 0, @game.turn_count
    Games::MoveService.call(@game, "north")
    @game.reload
    assert_equal 1, @game.turn_count
  end

  test "shrine cooldown decrements on move" do
    @game.update!(shrine_cooldown: 5)
    Games::MoveService.call(@game, "north")
    @game.reload
    assert_equal 4, @game.shrine_cooldown
  end

  test "shrine cooldown does not go below zero" do
    @game.update!(shrine_cooldown: 0)
    Games::MoveService.call(@game, "north")
    @game.reload
    assert_equal 0, @game.shrine_cooldown
  end

  test "strength buff turns decrement on move" do
    @hero.update!(strength_buff_turns: 3)
    Games::MoveService.call(@game, "north")
    @hero.reload
    assert_equal 2, @hero.strength_buff_turns
  end

  test "fog service is called after move" do
    Games::MoveService.call(@game, "north")
    hero_tile = @game.tiles.find_by(x: @hero.reload.x, y: @hero.y)
    assert hero_tile.visible?
  end

  test "win condition triggers when on exit with dragon dead" do
    # Kill dragon
    dragon = @game.monsters.find_by(monster_type: "Dragon")
    dragon.update!(hp: 0)

    # Place hero adjacent to exit (14, 14)
    @hero.update!(x: 13, y: 14)
    Games::MoveService.call(@game, "east")

    @game.reload
    assert @game.won?
  end

  test "no win if dragon still alive on exit" do
    @hero.update!(x: 13, y: 14)
    Games::MoveService.call(@game, "east")

    @game.reload
    assert @game.in_progress?
  end

  test "creates game log entry on move" do
    Games::MoveService.call(@game, "north")
    log = @game.game_logs.last
    assert_equal "move_north", log.action
    assert_equal 1, log.turn
  end

  test "invalid direction returns error" do
    result = Games::MoveService.call(@game, "up")
    assert_includes result, "Invalid direction"
  end
end
