require "test_helper"

class PickUpToolTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    @hero = @game.hero
  end

  test "picks up item from hero tile" do
    item = @game.items.find_by(name: "Rusty Sword")
    @hero.update!(x: item.x, y: item.y)

    response = PickUpTool.call(server_context: nil, item_name: "Rusty Sword")
    assert_instance_of MCP::Tool::Response, response
    text = response.content.first[:text]
    assert_includes text, "pick up"
  end

  test "returns no active game message when no game exists" do
    Game.destroy_all
    response = PickUpTool.call(server_context: nil, item_name: "Rusty Sword")
    text = response.content.first[:text]
    assert_equal "No active game.", text
  end
end
