class CheckStatsTool < MCP::Tool
  tool_name "check_stats"
  description "View your current stats, equipment, inventory, position, and level."

  def self.call(server_context:, **params)
    game = Game.in_progress.last
    return MCP::Tool::Response.new([{ type: "text", text: "No active game." }]) unless game

    result = Games::StateQuery.check_stats(game)
    MCP::Tool::Response.new([{ type: "text", text: result }])
  end
end
