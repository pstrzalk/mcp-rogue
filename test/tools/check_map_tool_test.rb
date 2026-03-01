require "test_helper"

class CheckMapToolTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    @hero = @game.hero
  end

  test "returns map with hero marker" do
    response = CheckMapTool.call(server_context: nil)
    assert_instance_of MCP::Tool::Response, response
    text = response.content.first[:text]
    assert_includes text, "@"
  end

  test "returns no active game message when no game exists" do
    Game.destroy_all
    response = CheckMapTool.call(server_context: nil)
    text = response.content.first[:text]
    assert_equal "No active game.", text
  end
end
