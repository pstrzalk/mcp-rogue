class PickUpTool < MCP::Tool
  tool_name "pick_up"
  description "Pick up an item from your current tile and add it to inventory."

  input_schema(
    properties: {
      item_name: {
        type: "string",
        description: "Name of the item to pick up"
      }
    },
    required: ["item_name"]
  )

  def self.call(server_context:, item_name:, **params)
    game = Game.in_progress.last
    return MCP::Tool::Response.new([{ type: "text", text: "No active game." }]) unless game

    result = Games::ItemService.pick_up(game, item_name)
    MCP::Tool::Response.new([{ type: "text", text: result }])
  end
end
