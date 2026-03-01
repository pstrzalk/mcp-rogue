require "test_helper"

class Games::ShrineServiceTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    @hero = @game.hero
  end

  test "heals hero to max HP" do
    shrine = @game.tiles.find_by(tile_type: :shrine)
    @hero.update!(x: shrine.x, y: shrine.y, hp: 30)

    result = Games::ShrineService.call(@game)
    @hero.reload
    assert_equal @hero.max_hp, @hero.hp
    assert_includes result, "fully healed"
  end

  test "sets shrine cooldown to 20" do
    shrine = @game.tiles.find_by(tile_type: :shrine)
    @hero.update!(x: shrine.x, y: shrine.y, hp: 50)

    Games::ShrineService.call(@game)
    @game.reload
    assert_equal 20, @game.shrine_cooldown
  end

  test "fails if not on shrine tile" do
    result = Games::ShrineService.call(@game)
    assert_includes result, "not standing on a shrine"
  end

  test "fails if cooldown is active" do
    shrine = @game.tiles.find_by(tile_type: :shrine)
    @hero.update!(x: shrine.x, y: shrine.y, hp: 50)
    @game.update!(shrine_cooldown: 10)

    result = Games::ShrineService.call(@game)
    assert_includes result, "dormant"
    assert_includes result, "10"
    @hero.reload
    assert_equal 50, @hero.hp
  end

  test "works when cooldown reaches 0 after moves" do
    shrine = @game.tiles.find_by(tile_type: :shrine)
    @hero.update!(x: shrine.x, y: shrine.y, hp: 50)

    # Use shrine first
    Games::ShrineService.call(@game)
    @hero.update!(hp: 50)

    # Simulate 20 moves decrementing cooldown
    @game.update!(shrine_cooldown: 0)

    result = Games::ShrineService.call(@game)
    @hero.reload
    assert_equal @hero.max_hp, @hero.hp
    assert_includes result, "fully healed"
  end

  test "creates game log entry" do
    shrine = @game.tiles.find_by(tile_type: :shrine)
    @hero.update!(x: shrine.x, y: shrine.y, hp: 50)

    Games::ShrineService.call(@game)
    log = @game.game_logs.last
    assert_equal "use_shrine", log.action
  end
end
