require "test_helper"

class Games::AgentTest < ActiveSupport::TestCase
  setup do
    @game = Games::Setup.call
    Games::FogService.call(@game)
  end

  test "sets agent_running to true on start and false on finish" do
    agent = build_agent(responses: [stop_response])

    agent.call

    @game.reload
    assert_not @game.agent_running?
  end

  test "stops when game is won" do
    @game.update!(status: :won)

    agent = build_agent(responses: [])

    agent.call

    @game.reload
    assert_not @game.agent_running?
  end

  test "stops when game is lost" do
    @game.update!(status: :lost)

    agent = build_agent(responses: [])

    agent.call

    @game.reload
    assert_not @game.agent_running?
  end

  test "executes tool calls from OpenAI response" do
    tool_calls_made = []
    responses = [
      tool_call_response([{ id: "call_1", name: "look_around", arguments: "{}" }]),
      stop_response
    ]

    agent = build_agent(responses: responses, tool_calls_made: tool_calls_made)

    agent.call

    assert_equal [["look_around", {}]], tool_calls_made
    @game.reload
    assert_not @game.agent_running?
  end

  test "handles multiple tool calls in a single response" do
    tool_calls_made = []
    responses = [
      tool_call_response([
        { id: "call_1", name: "look_around", arguments: "{}" },
        { id: "call_2", name: "check_stats", arguments: "{}" }
      ]),
      stop_response
    ]

    agent = build_agent(responses: responses, tool_calls_made: tool_calls_made)

    agent.call

    assert_equal [["look_around", {}], ["check_stats", {}]], tool_calls_made
  end

  test "stops after max retries on errors" do
    call_count = 0
    fake_openai = build_openai_client do |**_args|
      call_count += 1
      raise StandardError, "API error"
    end

    agent = build_agent_with_clients(openai: fake_openai)

    agent.call

    assert_equal Games::Agent::MAX_RETRIES, call_count
    @game.reload
    assert_not @game.agent_running?
  end

  test "resets retry count after a successful call" do
    call_count = 0
    responses = [
      tool_call_response([{ id: "call_1", name: "look_around", arguments: "{}" }])
    ]

    fallback = stop_response
    fake_openai = build_openai_client do |**_args|
      call_count += 1
      if call_count == 1
        raise StandardError, "API error"
      else
        responses.shift || fallback
      end
    end

    game = @game
    fake_mcp = build_mcp_client do |name, _args|
      game.update!(status: :won)
      { "content" => [{ "type" => "text", "text" => "Result of #{name}" }] }
    end

    agent = build_agent_with_clients(openai: fake_openai, mcp: fake_mcp)

    agent.call

    # 1 error + 1 successful tool call, then game_over breaks the loop
    assert_equal 2, call_count
    @game.reload
    assert_not @game.agent_running?
  end

  test "stops when game ends mid-tool-calls" do
    tool_calls_made = []
    responses = [
      tool_call_response([
        { id: "call_1", name: "look_around", arguments: "{}" },
        { id: "call_2", name: "check_stats", arguments: "{}" }
      ])
    ]

    game = @game
    fake_mcp = build_mcp_client do |name, args|
      tool_calls_made << [name, args]
      game.update!(status: :won) if name == "look_around"
      { "content" => [{ "type" => "text", "text" => "Result of #{name}" }] }
    end

    fallback = stop_response
    fake_openai = build_openai_client do |**_args|
      responses.shift || fallback
    end

    agent = Games::Agent.new(@game, mcp_client: fake_mcp, openai_client: fake_openai, delay: 0)

    agent.call

    # Only the first tool call should have been made before game ended
    assert_equal [["look_around", {}]], tool_calls_made
    @game.reload
    assert @game.won?
  end

  test "creates agent_decision records for tool call responses" do
    tool_calls_made = []
    responses = [
      tool_call_response([{ id: "call_1", name: "look_around", arguments: "{}" }])
    ]

    game = @game
    fake_mcp = build_mcp_client do |name, args|
      tool_calls_made << [name, args]
      game.update!(status: :won)
      { "content" => [{ "type" => "text", "text" => "Result of #{name}" }] }
    end
    fallback = stop_response
    fake_openai = build_openai_client { |**_args| responses.shift || fallback }
    agent = Games::Agent.new(@game, mcp_client: fake_mcp, openai_client: fake_openai, delay: 0)

    agent.call

    decisions = @game.agent_decisions.order(:sequence)
    assert_equal 1, decisions.count

    first = decisions.first
    assert_equal 1, first.sequence
    assert_equal 0, first.turn
    assert_not_nil first.response_message
    assert_equal 1, first.tool_executions.length
    assert_equal "look_around", first.tool_executions.first["name"]
    assert_not_nil first.game_state
    assert_not_nil first.game_state["hero"]
    assert_not_nil first.duration_ms
    assert_nil first.error

    # Token usage from mock
    assert_equal 100, first.token_usage["prompt_tokens"]
  end

  test "creates agent_decision record with game_state snapshot" do
    responses = [
      tool_call_response([{ id: "call_1", name: "look_around", arguments: "{}" }]),
      stop_response
    ]

    agent = build_agent(responses: responses)
    agent.call

    decision = @game.agent_decisions.first
    state = decision.game_state
    hero = state["hero"]

    assert_equal 100, hero["hp"]
    assert_equal 100, hero["max_hp"]
    assert_equal 1, hero["level"]
    assert_equal 0, hero["xp"]
    assert_equal 10, hero["base_atk"]
    assert_equal 5, hero["base_defense"]
    assert_not hero["in_combat"]
    assert_includes state.keys, "inventory"
    assert_includes state.keys, "turn_count"
    assert_includes state.keys, "shrine_cooldown"
  end

  test "creates agent_decision with error on failure" do
    call_count = 0
    fake_openai = build_openai_client do |**_args|
      call_count += 1
      raise StandardError, "API error"
    end

    agent = build_agent_with_clients(openai: fake_openai)
    agent.call

    decisions = @game.agent_decisions.order(:sequence)
    assert_equal Games::Agent::MAX_RETRIES, decisions.count
    decisions.each do |d|
      assert_equal "API error", d.error
    end
  end

  test "agent_decision sequence increments correctly" do
    call_count = 0
    responses = [
      tool_call_response([{ id: "call_1", name: "look_around", arguments: "{}" }]),
      tool_call_response([{ id: "call_2", name: "check_stats", arguments: "{}" }])
    ]

    game = @game
    fake_mcp = build_mcp_client do |name, _args|
      call_count += 1
      game.update!(status: :won) if call_count >= 2
      { "content" => [{ "type" => "text", "text" => "Result of #{name}" }] }
    end
    fallback = stop_response
    fake_openai = build_openai_client { |**_args| responses.shift || fallback }
    agent = Games::Agent.new(@game, mcp_client: fake_mcp, openai_client: fake_openai, delay: 0)

    agent.call

    sequences = @game.agent_decisions.order(:sequence).pluck(:sequence)
    assert_equal [1, 2], sequences
  end

  private

  def build_agent(responses:, tool_calls_made: [])
    fallback = stop_response
    fake_openai = build_openai_client { |**_args| responses.shift || fallback }
    fake_mcp = build_mcp_client do |name, args|
      tool_calls_made << [name, args]
      { "content" => [{ "type" => "text", "text" => "Result of #{name}" }] }
    end

    Games::Agent.new(@game, mcp_client: fake_mcp, openai_client: fake_openai, delay: 0)
  end

  def build_agent_with_clients(openai:, mcp: nil)
    mcp ||= build_mcp_client { |name, _args|
      { "content" => [{ "type" => "text", "text" => "Result of #{name}" }] }
    }
    Games::Agent.new(@game, mcp_client: mcp, openai_client: openai, delay: 0)
  end

  def build_openai_client(&block)
    client = Object.new
    client.define_singleton_method(:chat, &block)
    client
  end

  def build_mcp_client(&call_tool_block)
    client = Object.new
    client.define_singleton_method(:to_openai_tools) do
      [{ type: "function", function: { name: "look_around" } }]
    end
    client.define_singleton_method(:call_tool, &call_tool_block)
    client.define_singleton_method(:cleanup) { nil }
    client
  end

  def tool_call_response(tool_calls)
    {
      "choices" => [{
        "message" => {
          "role" => "assistant",
          "content" => nil,
          "tool_calls" => tool_calls.map { |tc|
            {
              "id" => tc[:id],
              "type" => "function",
              "function" => {
                "name" => tc[:name],
                "arguments" => tc[:arguments]
              }
            }
          }
        },
        "finish_reason" => "tool_calls"
      }],
      "usage" => { "prompt_tokens" => 100, "completion_tokens" => 20, "total_tokens" => 120 }
    }
  end

  def stop_response
    {
      "choices" => [{
        "message" => {
          "role" => "assistant",
          "content" => "I'll stop here.",
          "tool_calls" => nil
        },
        "finish_reason" => "stop"
      }],
      "usage" => { "prompt_tokens" => 50, "completion_tokens" => 10, "total_tokens" => 60 }
    }
  end

end
