require "test_helper"

class LookAroundToolTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    @hero = @game.hero
  end

  test "returns surroundings for active game" do
    response = LookAroundTool.call(server_context: nil)
    assert_instance_of MCP::Tool::Response, response
    text = response.content.first[:text]
    assert_includes text, "dungeon entrance"
  end

  test "returns no active game message when no game exists" do
    Game.destroy_all
    response = LookAroundTool.call(server_context: nil)
    text = response.content.first[:text]
    assert_equal "No active game.", text
  end
end
