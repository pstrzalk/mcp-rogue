require "test_helper"

class UseItemToolTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    @hero = @game.hero
  end

  test "uses consumable item from inventory" do
    potion = @game.items.where(name: "Health Potion").first
    potion.update!(x: nil, y: nil, picked_up: true)
    @hero.update!(hp: 50)

    response = UseItemTool.call(server_context: nil, item_name: "Health Potion")
    assert_instance_of MCP::Tool::Response, response
    text = response.content.first[:text]
    assert_includes text, "restore"
  end

  test "returns no active game message when no game exists" do
    Game.destroy_all
    response = UseItemTool.call(server_context: nil, item_name: "Health Potion")
    text = response.content.first[:text]
    assert_equal "No active game.", text
  end
end
