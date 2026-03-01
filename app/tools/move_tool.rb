class MoveTool < MCP::Tool
  tool_name "move"
  description "Move the hero one tile in a direction. Moving onto a monster starts combat."

  input_schema(
    properties: {
      direction: {
        type: "string",
        description: "Direction to move",
        enum: %w[north south east west]
      }
    },
    required: ["direction"]
  )

  def self.call(server_context:, direction:, **params)
    game = Game.in_progress.last
    return MCP::Tool::Response.new([{ type: "text", text: "No active game." }]) unless game

    result = Games::MoveService.call(game, direction)
    MCP::Tool::Response.new([{ type: "text", text: result }])
  end
end
