require "test_helper"

class MoveToolTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    @hero = @game.hero
  end

  test "moves hero in valid direction" do
    response = MoveTool.call(server_context: nil, direction: "north")
    assert_instance_of MCP::Tool::Response, response
    text = response.content.first[:text]
    assert_includes text, "north"
    @hero.reload
    assert_equal 13, @hero.y
  end

  test "returns no active game message when no game exists" do
    Game.destroy_all
    response = MoveTool.call(server_context: nil, direction: "north")
    text = response.content.first[:text]
    assert_equal "No active game.", text
  end
end
