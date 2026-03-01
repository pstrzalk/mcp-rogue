class LookAroundTool < MCP::Tool
  tool_name "look_around"
  description "Look at your surroundings. Returns visible tiles, monsters, items, doors, and shrines within your vision radius."

  def self.call(server_context:, **params)
    game = Game.in_progress.last
    return MCP::Tool::Response.new([{ type: "text", text: "No active game." }]) unless game

    result = Games::StateQuery.look_around(game)
    MCP::Tool::Response.new([{ type: "text", text: result }])
  end
end
