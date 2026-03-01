require "test_helper"

class CheckStatsToolTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    @hero = @game.hero
  end

  test "returns hero stats" do
    response = CheckStatsTool.call(server_context: nil)
    assert_instance_of MCP::Tool::Response, response
    text = response.content.first[:text]
    assert_includes text, "Hero Stats"
    assert_includes text, "HP:"
    assert_includes text, "ATK:"
    assert_includes text, "Level:"
  end

  test "returns no active game message when no game exists" do
    Game.destroy_all
    response = CheckStatsTool.call(server_context: nil)
    text = response.content.first[:text]
    assert_equal "No active game.", text
  end
end
