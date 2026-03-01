class OpenDoorTool < MCP::Tool
  tool_name "open_door"
  description "Open a door in the given direction using the required key item."

  input_schema(
    properties: {
      direction: {
        type: "string",
        description: "Direction of the door to open",
        enum: %w[north south east west]
      }
    },
    required: ["direction"]
  )

  def self.call(server_context:, direction:, **params)
    game = Game.in_progress.last
    return MCP::Tool::Response.new([{ type: "text", text: "No active game." }]) unless game

    result = Games::DoorService.call(game, direction)
    MCP::Tool::Response.new([{ type: "text", text: result }])
  end
end
