require "test_helper"

class EquipToolTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    @hero = @game.hero
  end

  test "equips item from inventory" do
    sword = @game.items.find_by(name: "Rusty Sword")
    sword.update!(x: nil, y: nil, picked_up: true)

    response = EquipTool.call(server_context: nil, item_name: "Rusty Sword")
    assert_instance_of MCP::Tool::Response, response
    text = response.content.first[:text]
    assert_includes text, "equip"
  end

  test "returns no active game message when no game exists" do
    Game.destroy_all
    response = EquipTool.call(server_context: nil, item_name: "Rusty Sword")
    text = response.content.first[:text]
    assert_equal "No active game.", text
  end
end
