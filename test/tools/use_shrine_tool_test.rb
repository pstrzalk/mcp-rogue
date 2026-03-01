require "test_helper"

class UseShrinToolTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    @hero = @game.hero
  end

  test "returns error when not on shrine" do
    response = UseShrineTool.call(server_context: nil)
    assert_instance_of MCP::Tool::Response, response
    text = response.content.first[:text]
    assert_includes text, "not standing on a shrine"
  end

  test "heals hero when on shrine" do
    shrine_tile = @game.tiles.find_by(tile_type: :shrine)
    @hero.update!(x: shrine_tile.x, y: shrine_tile.y, hp: 50)

    response = UseShrineTool.call(server_context: nil)
    text = response.content.first[:text]
    assert_includes text, "fully healed"
  end

  test "returns no active game message when no game exists" do
    Game.destroy_all
    response = UseShrineTool.call(server_context: nil)
    text = response.content.first[:text]
    assert_equal "No active game.", text
  end
end
