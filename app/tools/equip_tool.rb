class EquipTool < MCP::Tool
  tool_name "equip"
  description "Equip a weapon, armor, or accessory from your inventory. Only works outside combat."

  input_schema(
    properties: {
      item_name: {
        type: "string",
        description: "Name of the item to equip"
      }
    },
    required: ["item_name"]
  )

  def self.call(server_context:, item_name:, **params)
    game = Game.in_progress.last
    return MCP::Tool::Response.new([{ type: "text", text: "No active game." }]) unless game

    result = Games::ItemService.equip(game, item_name)
    MCP::Tool::Response.new([{ type: "text", text: result }])
  end
end
