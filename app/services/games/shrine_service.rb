module Games
  class ShrineService
    COOLDOWN = 20

    def self.call(game)
      new(game).call
    end

    def initialize(game)
      @game = game
      @hero = game.hero
    end

    def call
      tile = @game.tiles.find_by(x: @hero.x, y: @hero.y)
      return "You are not standing on a shrine." unless tile&.shrine?

      if @game.shrine_cooldown > 0
        return "The shrine is dormant. It will recharge in #{@game.shrine_cooldown} moves."
      end

      healed = @hero.max_hp - @hero.hp
      @hero.update!(hp: @hero.max_hp)
      @game.update!(shrine_cooldown: COOLDOWN)

      result = "The shrine glows with warm light. You are fully healed! (+#{healed} HP, now #{@hero.hp}/#{@hero.max_hp})"
      log_action("use_shrine", result)
      result
    end

    private

    def log_action(action, result)
      @game.game_logs.create!(turn: @game.turn_count, action: action, result: result)
    end
  end
end
