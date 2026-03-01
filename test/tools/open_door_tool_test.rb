require "test_helper"

class OpenDoorToolTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    @hero = @game.hero
  end

  test "returns error when no door in direction" do
    response = OpenDoorTool.call(server_context: nil, direction: "north")
    assert_instance_of MCP::Tool::Response, response
    text = response.content.first[:text]
    assert_includes text, "no door"
  end

  test "returns requires key when missing key" do
    # Position hero next to Iron Door at (3, 7), approach from south
    @hero.update!(x: 3, y: 8)
    response = OpenDoorTool.call(server_context: nil, direction: "north")
    text = response.content.first[:text]
    assert_includes text, "Iron Key"
  end

  test "returns no active game message when no game exists" do
    Game.destroy_all
    response = OpenDoorTool.call(server_context: nil, direction: "north")
    text = response.content.first[:text]
    assert_equal "No active game.", text
  end
end
