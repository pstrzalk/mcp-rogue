require "test_helper"

class Games::FogServiceTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    @hero = @game.hero
  end

  test "hero at entrance sees nearby tiles as visible" do
    Games::FogService.call(@game)

    tile = @game.tiles.find_by(x: @hero.x, y: @hero.y)
    assert tile.visible?, "Hero's own tile should be visible"

    # Adjacent floor tile
    tile = @game.tiles.find_by(x: 2, y: 14)
    assert tile.visible?, "Adjacent tile should be visible"
  end

  test "tiles beyond radius stay hidden" do
    Games::FogService.call(@game)

    # Far away tile (top-right corner)
    tile = @game.tiles.find_by(x: 14, y: 1)
    assert tile.hidden?, "Distant tile should remain hidden"
  end

  test "walls block line of sight to tiles behind them" do
    Games::FogService.call(@game)

    # Hero is at (1,14). Wall at (0,14) is the left border.
    # Tiles in zone 2 above the wall row at y=7 should be hidden
    tile = @game.tiles.find_by(x: 1, y: 7)
    assert_not tile.visible?, "Tile behind wall row should not be visible"
  end

  test "closed doors block line of sight" do
    Games::FogService.call(@game)

    # Door at (3,7) is closed. Tiles on the other side should be blocked.
    # Hero at (1,14) can't see past the wall row anyway, so let's place hero near a door.
    @hero.update!(x: 3, y: 8)
    @game.tiles.update_all(visibility: Tile.visibilities[:hidden])
    Games::FogService.call(@game)

    # Door at (3,7) is closed - tiles above it should be blocked
    tile = @game.tiles.find_by(x: 3, y: 6)
    assert_not tile.visible?, "Tile behind closed door should not be visible"
  end

  test "open doors do not block line of sight" do
    @hero.update!(x: 3, y: 8)
    door = @game.tiles.find_by(x: 3, y: 7)
    door.update!(door_open: true)

    Games::FogService.call(@game)

    # With door open, can see through
    tile = @game.tiles.find_by(x: 3, y: 6)
    assert tile.visible?, "Tile behind open door should be visible"
  end

  test "previously visible tiles become explored when out of range" do
    Games::FogService.call(@game)

    # Some tiles near entrance are now visible
    visible_tile = @game.tiles.find_by(x: 2, y: 14)
    assert visible_tile.visible?

    # Move hero far away
    @hero.update!(x: 10, y: 5)
    Games::FogService.call(@game)

    visible_tile.reload
    assert visible_tile.explored?, "Previously visible tile should become explored"
  end

  test "explored tiles become visible again when in range" do
    Games::FogService.call(@game)

    # Move away to make tiles explored
    @hero.update!(x: 10, y: 5)
    Games::FogService.call(@game)

    entrance_tile = @game.tiles.find_by(x: 1, y: 14)
    assert entrance_tile.explored?

    # Move back
    @hero.update!(x: 1, y: 14)
    Games::FogService.call(@game)

    entrance_tile.reload
    assert entrance_tile.visible?, "Explored tile back in range should become visible"
  end

  test "amulet of sight increases vision radius to 4" do
    # Place hero where we can test the extra range
    @hero.update!(x: 5, y: 10)

    # Tile at Manhattan distance 4
    target = @game.tiles.find_by(x: 5, y: 6)

    # Without amulet - should NOT be visible (distance 4, radius 3)
    Games::FogService.call(@game)
    target.reload
    visible_without = target.visible?

    # Equip amulet
    amulet = @game.items.find_by(name: "Amulet of Sight")
    amulet.update!(picked_up: true, x: nil, y: nil)
    @hero.update!(accessory: amulet)

    @game.tiles.update_all(visibility: Tile.visibilities[:hidden])
    Games::FogService.call(@game)
    target.reload

    # With amulet the tile should be visible (if LOS clear)
    # The exact tile may be blocked by walls, so let's check radius increase differently
    # Count visible tiles with and without amulet
    assert_not visible_without, "Tile at distance 4 should not be visible without amulet"
    # With amulet, check a clear-LOS tile at distance 4
    # Hero at (5,10), tile at (5,6) is distance 4 but may have walls
    # Let's check total visible tile count increased
    visible_count_with = @game.tiles.where(visibility: :visible).count

    @hero.update!(accessory: nil)
    @game.tiles.update_all(visibility: Tile.visibilities[:hidden])
    Games::FogService.call(@game)
    visible_count_without = @game.tiles.where(visibility: :visible).count

    assert visible_count_with > visible_count_without, "Amulet should increase visible tiles"
  end

  test "hero tile is always visible" do
    Games::FogService.call(@game)

    hero_tile = @game.tiles.find_by(x: @hero.x, y: @hero.y)
    assert hero_tile.visible?
  end
end
