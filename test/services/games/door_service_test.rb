require "test_helper"

class Games::DoorServiceTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    @hero = @game.hero
  end

  test "opens door with correct key" do
    # Door at (3,7) requires Iron Key. Hero at (3,8) faces north.
    @hero.update!(x: 3, y: 8)
    iron_key = @game.items.find_by(name: "Iron Key")
    iron_key.update!(picked_up: true, x: nil, y: nil)

    result = Games::DoorService.call(@game, "north")
    door = @game.tiles.find_by(x: 3, y: 7)
    assert door.door_open?
    assert_includes result, "Iron Key"
  end

  test "key is consumed after opening door" do
    @hero.update!(x: 3, y: 8)
    iron_key = @game.items.find_by(name: "Iron Key")
    iron_key.update!(picked_up: true, x: nil, y: nil)

    Games::DoorService.call(@game, "north")
    iron_key.reload
    assert iron_key.used?
  end

  test "fails without key" do
    @hero.update!(x: 3, y: 8)
    result = Games::DoorService.call(@game, "north")
    assert_includes result, "need"
    assert_includes result, "Iron Key"

    door = @game.tiles.find_by(x: 3, y: 7)
    assert_not door.door_open?
  end

  test "fails if no door in direction" do
    @hero.update!(x: 2, y: 14)
    result = Games::DoorService.call(@game, "north")
    assert_includes result, "no door"
  end

  test "fails if door already open" do
    @hero.update!(x: 3, y: 8)
    door = @game.tiles.find_by(x: 3, y: 7)
    door.update!(door_open: true)

    result = Games::DoorService.call(@game, "north")
    assert_includes result, "already open"
  end

  test "crystal door requires Crystal Key" do
    # Door at (6,4). Hero at (5,4) faces east.
    @hero.update!(x: 5, y: 4)
    crystal_key = @game.items.find_by(name: "Crystal Key")
    crystal_key.update!(picked_up: true, x: nil, y: nil)

    result = Games::DoorService.call(@game, "east")
    door = @game.tiles.find_by(x: 6, y: 4)
    assert door.door_open?
    assert_includes result, "Crystal Key"
  end

  test "fire seal requires Fire Scroll" do
    # Door at (8,11). Hero at (8,10) faces south.
    @hero.update!(x: 8, y: 10)

    # First try without key
    result = Games::DoorService.call(@game, "south")
    assert_includes result, "Fire Scroll"

    fire_scroll = @game.items.create!(name: "Fire Scroll", item_type: :key_item, picked_up: true)
    result = Games::DoorService.call(@game, "south")
    door = @game.tiles.find_by(x: 8, y: 11)
    assert door.door_open?
  end

  test "shadow gate requires Shadow Rune" do
    # Door at (13,11). Hero at (13,10) faces south.
    @hero.update!(x: 13, y: 10)
    shadow_rune = @game.items.create!(name: "Shadow Rune", item_type: :key_item, picked_up: true)

    result = Games::DoorService.call(@game, "south")
    door = @game.tiles.find_by(x: 13, y: 11)
    assert door.door_open?
    assert_includes result, "Shadow Rune"
  end

  test "creates game log entry" do
    @hero.update!(x: 3, y: 8)
    iron_key = @game.items.find_by(name: "Iron Key")
    iron_key.update!(picked_up: true, x: nil, y: nil)

    Games::DoorService.call(@game, "north")
    log = @game.game_logs.last
    assert_equal "open_door", log.action
  end
end
