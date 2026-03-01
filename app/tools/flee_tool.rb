class FleeTool < MCP::Tool
  tool_name "flee"
  description "Attempt to flee from combat. 50% success chance."

  def self.call(server_context:, **params)
    game = Game.in_progress.last
    return MCP::Tool::Response.new([{ type: "text", text: "No active game." }]) unless game

    result = Games::CombatService.flee(game)
    MCP::Tool::Response.new([{ type: "text", text: result }])
  end
end
