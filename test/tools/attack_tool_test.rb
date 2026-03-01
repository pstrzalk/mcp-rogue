require "test_helper"

class AttackToolTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    @hero = @game.hero
  end

  test "attacks monster when in combat" do
    monster = @game.monsters.alive.first
    @hero.update!(x: monster.x, y: monster.y, in_combat: true, previous_x: 1, previous_y: 14)

    response = AttackTool.call(server_context: nil)
    assert_instance_of MCP::Tool::Response, response
    text = response.content.first[:text]
    assert_includes text, "strike"
  end

  test "returns error when not in combat" do
    response = AttackTool.call(server_context: nil)
    text = response.content.first[:text]
    assert_includes text, "not in combat"
  end

  test "returns no active game message when no game exists" do
    Game.destroy_all
    response = AttackTool.call(server_context: nil)
    text = response.content.first[:text]
    assert_equal "No active game.", text
  end
end
