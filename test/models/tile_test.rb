require "test_helper"

class TileTest < ActiveSupport::TestCase
  setup do
    @game = Game.create!
  end

  test "tile_type enum" do
    tile = @game.tiles.create!(x: 0, y: 0, tile_type: :wall)
    assert tile.wall?

    tile.update!(tile_type: :floor)
    assert tile.floor?
  end

  test "tile_type enum includes all types" do
    expected = %w[floor wall door entrance exit shrine]
    assert_equal expected, Tile.tile_types.keys
  end

  test "visibility enum" do
    tile = @game.tiles.create!(x: 0, y: 0, tile_type: :floor)
    assert tile.hidden?

    tile.visible!
    assert tile.visible?

    tile.explored!
    assert tile.explored?
  end

  test "validates presence of x and y" do
    tile = Tile.new(game: @game, tile_type: :floor)
    assert_not tile.valid?
    assert_includes tile.errors[:x], "can't be blank"
    assert_includes tile.errors[:y], "can't be blank"
  end

  test "unique constraint on game_id, x, y" do
    @game.tiles.create!(x: 0, y: 0, tile_type: :floor)
    assert_raises(ActiveRecord::RecordNotUnique) do
      @game.tiles.create!(x: 0, y: 0, tile_type: :wall)
    end
  end

  test "same coordinates allowed on different games" do
    game2 = Game.create!
    @game.tiles.create!(x: 0, y: 0, tile_type: :floor)
    tile2 = game2.tiles.create!(x: 0, y: 0, tile_type: :floor)
    assert tile2.persisted?
  end
end
