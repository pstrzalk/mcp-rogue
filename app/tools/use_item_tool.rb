class UseItemTool < MCP::Tool
  tool_name "use_item"
  description "Use a consumable item from your inventory. Works in and out of combat."

  input_schema(
    properties: {
      item_name: {
        type: "string",
        description: "Name of the item to use"
      }
    },
    required: ["item_name"]
  )

  def self.call(server_context:, item_name:, **params)
    game = Game.in_progress.last
    return MCP::Tool::Response.new([{ type: "text", text: "No active game." }]) unless game

    result = Games::ItemService.use_item(game, item_name)
    MCP::Tool::Response.new([{ type: "text", text: result }])
  end
end
