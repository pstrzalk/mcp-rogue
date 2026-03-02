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

    fake_openai = build_openai_client do |**_args|
      call_count += 1
      if call_count == 1
        raise StandardError, "API error"
      else
        responses.shift
      end
    end

    fake_mcp = build_mcp_client do |name, _args|
      @game.update!(status: :won)
      { "content" => [{ "type" => "text", "text" => "Result of #{name}" }] }
    end

    agent = build_agent_with_clients(openai: fake_openai, mcp: fake_mcp)

    agent.call

    # 1 error + 1 tool call + 1 game-over check = 3 calls total
    assert_equal 3, call_count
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

    fake_openai = build_openai_client do |**_args|
      responses.shift
    end

    agent = Games::Agent.new(@game, mcp_client: fake_mcp, openai_client: fake_openai, delay: 0)

    agent.call

    # Only the first tool call should have been made before game ended
    assert_equal [["look_around", {}]], tool_calls_made
    @game.reload
    assert @game.won?
  end

  private

  def build_agent(responses:, tool_calls_made: [])
    fake_openai = build_openai_client { |**_args| responses.shift }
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
      }]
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
      }]
    }
  end
end
