class GetGameLogTool < MCP::Tool
  tool_name "get_game_log"
  description "View recent game log entries. Helps remember what you have done."

  input_schema(
    properties: {
      last_n: {
        type: "integer",
        description: "Number of recent log entries to return (default: 10)"
      }
    }
  )

  def self.call(server_context:, last_n: nil, **params)
    game = Game.in_progress.last
    return MCP::Tool::Response.new([{ type: "text", text: "No active game." }]) unless game

    result = if last_n
      Games::StateQuery.get_game_log(game, last_n: last_n)
    else
      Games::StateQuery.get_game_log(game)
    end
    MCP::Tool::Response.new([{ type: "text", text: result }])
  end
end
