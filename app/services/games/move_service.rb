module Games
  class MoveService
    DIRECTIONS = {
      "north" => [ 0, -1 ],
      "south" => [ 0, 1 ],
      "east"  => [ 1, 0 ],
      "west"  => [ -1, 0 ]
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
      return "You can't move while in combat!" if @hero.in_combat?

      dx, dy = DIRECTIONS[@direction]
      return "Invalid direction: #{@direction}" unless dx

      target_x = @hero.x + dx
      target_y = @hero.y + dy

      tile = @game.tiles.find_by(x: target_x, y: target_y)
      return "You can't move there - it's out of bounds." unless tile
      if tile.wall? || (tile.door? && !tile.door_open?)
        available = available_directions
        hint = available.any? ? " You can also go: #{available.join(', ')}." : ""
        if tile.wall?
          return "A solid wall blocks your path to the #{@direction}.#{hint}"
        else
          return "A closed door blocks your path. You need to open it first.#{hint}"
        end
      end

      result = nil
      ActiveRecord::Base.transaction do
        @hero.update!(x: target_x, y: target_y)
        advance_turn

        result = "You move #{@direction} to (#{target_x}, #{target_y})."

        # Check for monster
        monster = @game.monsters.alive.find_by(x: target_x, y: target_y)
        if monster
          @hero.update!(in_combat: true, previous_x: target_x - dx, previous_y: target_y - dy)
          result += " A #{monster.monster_type} blocks your way! Combat begins!"
        end

        Games::FogService.call(@game)

        # Check win condition
        if tile.exit? && @game.monsters.alive.where(monster_type: "Dragon").none?
          @game.won!
          result += " You have escaped the dungeon! Victory!"
        end

        log_action("move_#{@direction}", result)
      end
      result
    end

    private

    def available_directions
      DIRECTIONS.filter_map do |dir, (dx, dy)|
        next if dir == @direction
        t = @game.tiles.find_by(x: @hero.x + dx, y: @hero.y + dy)
        next unless t
        next if t.wall?
        next if t.door? && !t.door_open?
        dir
      end
    end

    def advance_turn
      @game.increment!(:turn_count)
      @game.decrement!(:shrine_cooldown) if @game.shrine_cooldown > 0
      @hero.decrement!(:strength_buff_turns) if @hero.strength_buff_turns > 0
    end

    def log_action(action, result)
      @game.game_logs.create!(turn: @game.turn_count, action: action, result: result)
    end
  end
end
