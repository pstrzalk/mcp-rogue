require "test_helper"

class AgentDecisionTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
  end

  test "belongs to game" do
    decision = AgentDecision.new(game: @game, sequence: 1, turn: 0)
    assert_equal @game, decision.game
  end

  test "validates presence of sequence and turn" do
    decision = AgentDecision.new(game: @game)
    assert_not decision.valid?
    assert_includes decision.errors[:sequence], "can't be blank"
    assert_includes decision.errors[:turn], "can't be blank"
  end

  test "validates uniqueness of sequence per game" do
    AgentDecision.create!(game: @game, sequence: 1, turn: 0)
    duplicate = AgentDecision.new(game: @game, sequence: 1, turn: 0)
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:sequence], "has already been taken"
  end

  test "allows same sequence across different games" do
    game2 = Games::Setup.call
    AgentDecision.create!(game: @game, sequence: 1, turn: 0)
    decision = AgentDecision.new(game: game2, sequence: 1, turn: 0)
    assert decision.valid?
  end

  test "stores JSON fields" do
    decision = AgentDecision.create!(
      game: @game,
      sequence: 1,
      turn: 5,
      input_messages: [{ "role" => "user", "content" => "hello" }],
      response_message: { "role" => "assistant", "tool_calls" => [] },
      tool_executions: [{ "name" => "move", "args" => { "direction" => "north" }, "duration_ms" => 45 }],
      token_usage: { "prompt_tokens" => 100, "completion_tokens" => 20, "total_tokens" => 120 },
      game_state: { "hero" => { "hp" => 85 }, "turn_count" => 5 },
      messages_count: 10,
      duration_ms: 500
    )

    decision.reload
    assert_equal "user", decision.input_messages.first["role"]
    assert_equal "assistant", decision.response_message["role"]
    assert_equal "move", decision.tool_executions.first["name"]
    assert_equal 100, decision.token_usage["prompt_tokens"]
    assert_equal 85, decision.game_state["hero"]["hp"]
    assert_equal 10, decision.messages_count
    assert_equal 500, decision.duration_ms
  end

  test "game has_many agent_decisions" do
    AgentDecision.create!(game: @game, sequence: 1, turn: 0)
    AgentDecision.create!(game: @game, sequence: 2, turn: 1)
    assert_equal 2, @game.agent_decisions.count
  end

  test "destroying game destroys agent_decisions" do
    AgentDecision.create!(game: @game, sequence: 1, turn: 0)
    @game.destroy!
    assert_equal 0, AgentDecision.count
  end
end
