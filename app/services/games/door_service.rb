module Games
  class DoorService
    DOOR_KEYS = {
      [ 3, 7 ]  => "Iron Key",
      [ 6, 4 ]  => "Crystal Key",
      [ 8, 11 ] => "Fire Scroll",
      [ 13, 11 ] => "Shadow Rune"
    }.freeze

    def self.call(game, direction)
      new(game, direction).call
    end

    def initialize(game, direction)
      @game = game
      @hero = game.hero
      @direction = direction
    end

    def call
      dx, dy = MoveService::DIRECTIONS[@direction]
      return "Invalid direction: #{@direction}" unless dx

      target_x = @hero.x + dx
      target_y = @hero.y + dy

      tile = @game.tiles.find_by(x: target_x, y: target_y)
      return "There is no door in that direction." unless tile&.door?
      return "That door is already open." if tile.door_open?

      required_key = DOOR_KEYS[[ target_x, target_y ]]
      return "This door cannot be opened." unless required_key

      key = find_key(required_key)
      return "You need a #{required_key} to open this door." unless key

      result = nil
      ActiveRecord::Base.transaction do
        key.update!(used: true)
        tile.update!(door_open: true)

        Games::FogService.call(@game)

        result = "You use the #{required_key} to open the door. The #{required_key} crumbles to dust."
        log_action("open_door", result)
        @game.touch
      end
      result
    end

    private

    def find_key(key_name)
      equipped_ids = [ @hero.weapon_id, @hero.armor_id, @hero.accessory_id ].compact
      scope = @game.items.where(name: key_name, picked_up: true, used: false)
      scope = scope.where.not(id: equipped_ids) if equipped_ids.any?
      scope.first
    end

    def log_action(action, result)
      @game.game_logs.create!(turn: @game.turn_count, action: action, result: result)
    end
  end
end
