require "test_helper"

class GetGameLogToolTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    @hero = @game.hero
  end

  test "returns log entries after actions" do
    Games::MoveService.call(@game, "north")
    response = GetGameLogTool.call(server_context: nil)
    assert_instance_of MCP::Tool::Response, response
    text = response.content.first[:text]
    assert_includes text, "Turn"
  end

  test "returns no log entries when empty" do
    response = GetGameLogTool.call(server_context: nil)
    text = response.content.first[:text]
    assert_includes text, "No log entries"
  end

  test "accepts last_n parameter" do
    3.times { Games::MoveService.call(@game.reload, "north") }
    response = GetGameLogTool.call(server_context: nil, last_n: 1)
    text = response.content.first[:text]
    lines = text.strip.split("\n")
    assert_equal 1, lines.size
  end

  test "returns no active game message when no game exists" do
    Game.destroy_all
    response = GetGameLogTool.call(server_context: nil)
    text = response.content.first[:text]
    assert_equal "No active game.", text
  end
end
