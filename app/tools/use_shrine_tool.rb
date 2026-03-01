class UseShrineTool < MCP::Tool
  tool_name "use_shrine"
  description "Activate a healing shrine to fully restore HP. Must be standing on a shrine."

  def self.call(server_context:, **params)
    game = Game.in_progress.last
    return MCP::Tool::Response.new([{ type: "text", text: "No active game." }]) unless game

    result = Games::ShrineService.call(game)
    MCP::Tool::Response.new([{ type: "text", text: result }])
  end
end
