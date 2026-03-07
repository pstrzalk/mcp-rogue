module Games
  class FogService
    def self.call(game)
      new(game).call
    end

    def initialize(game)
      @game = game
      @hero = game.hero
      @vision_radius = base_vision_radius
    end

    def call
      visible_positions = calculate_visible_positions
      update_tile_visibility(visible_positions)
    end

    private

    def base_vision_radius
      radius = 3
      if @hero.accessory&.effect_type == "vision_bonus"
        radius += @hero.accessory.effect_value
      end
      radius
    end

    def calculate_visible_positions
      positions = Set.new
      hero_x, hero_y = @hero.x, @hero.y

      (-@vision_radius..@vision_radius).each do |dx|
        (-@vision_radius..@vision_radius).each do |dy|
          next if dx.abs + dy.abs > @vision_radius

          tx, ty = hero_x + dx, hero_y + dy
          next if tx < 0 || tx > 15 || ty < 0 || ty > 15

          if line_of_sight_clear?(hero_x, hero_y, tx, ty)
            positions.add([ tx, ty ])
          end
        end
      end

      positions
    end

    def line_of_sight_clear?(x0, y0, x1, y1)
      points = bresenham(x0, y0, x1, y1)
      hero_on_door = find_tile(x0, y0)&.door?

      # Check intermediate points (skip start and end)
      points[1...-1].each do |px, py|
        tile = find_tile(px, py)
        return false if tile.nil?

        # When hero stands in a doorway, adjacent walls (the door frame)
        # don't block line of sight - you can see past the frame
        if hero_on_door && tile.wall? && (px - x0).abs <= 1 && (py - y0).abs <= 1
          next
        end

        return false if tile.wall? || (tile.door? && !tile.door_open?)
      end
      true
    end

    def bresenham(x0, y0, x1, y1)
      points = []
      dx = (x1 - x0).abs
      dy = (y1 - y0).abs
      sx = x0 < x1 ? 1 : -1
      sy = y0 < y1 ? 1 : -1
      err = dx - dy

      loop do
        points << [ x0, y0 ]
        break if x0 == x1 && y0 == y1

        e2 = 2 * err
        if e2 > -dy
          err -= dy
          x0 += sx
        end
        if e2 < dx
          err += dx
          y0 += sy
        end
      end

      points
    end

    def find_tile(x, y)
      @tiles_cache ||= Tile.where(game_id: @game.id).index_by { |t| [ t.x, t.y ] }
      @tiles_cache[[ x, y ]]
    end

    def update_tile_visibility(visible_positions)
      # Mark previously visible tiles as explored (if no longer in range)
      @game.tiles.where(visibility: :visible)
        .where.not([ :x, :y ] => visible_positions.to_a)
        .update_all(visibility: Tile.visibilities[:explored])

      # Mark newly visible tiles
      @game.tiles.where([ :x, :y ] => visible_positions.to_a)
        .where.not(visibility: :visible)
        .update_all(visibility: Tile.visibilities[:visible])
    end
  end
end
