require "test_helper"

class FleeToolTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    @hero = @game.hero
  end

  test "attempts to flee when in combat" do
    monster = @game.monsters.alive.first
    @hero.update!(x: monster.x, y: monster.y, in_combat: true, previous_x: 1, previous_y: 14)

    response = FleeTool.call(server_context: nil)
    assert_instance_of MCP::Tool::Response, response
    text = response.content.first[:text]
    assert_match(/flee|fail/i, text)
  end

  test "returns error when not in combat" do
    response = FleeTool.call(server_context: nil)
    text = response.content.first[:text]
    assert_includes text, "not in combat"
  end

  test "returns no active game message when no game exists" do
    Game.destroy_all
    response = FleeTool.call(server_context: nil)
    text = response.content.first[:text]
    assert_equal "No active game.", text
  end
end
