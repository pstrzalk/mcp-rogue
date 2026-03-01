class CheckMapTool < MCP::Tool
  tool_name "check_map"
  description "View a text mini-map of explored and visible tiles. Hidden areas shown as \"?\"."

  def self.call(server_context:, **params)
    game = Game.in_progress.last
    return MCP::Tool::Response.new([{ type: "text", text: "No active game." }]) unless game

    result = Games::StateQuery.check_map(game)
    MCP::Tool::Response.new([{ type: "text", text: result }])
  end
end
