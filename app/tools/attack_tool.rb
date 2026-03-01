class AttackTool < MCP::Tool
  tool_name "attack"
  description "Attack the monster you are in combat with. Resolves one combat round."

  def self.call(server_context:, **params)
    game = Game.in_progress.last
    return MCP::Tool::Response.new([{ type: "text", text: "No active game." }]) unless game

    result = Games::CombatService.attack(game)
    MCP::Tool::Response.new([{ type: "text", text: result }])
  end
end
