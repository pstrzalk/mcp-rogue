require "test_helper"

class GameLogTest < ActiveSupport::TestCase
  setup do
    @game = Game.create!
  end

  test "validates turn and action presence" do
    log = GameLog.new(game: @game)
    assert_not log.valid?
    assert_includes log.errors[:turn], "can't be blank"
    assert_includes log.errors[:action], "can't be blank"
  end

  test "creates valid game log" do
    log = @game.game_logs.create!(turn: 1, action: "move", result: "Moved north")
    assert_equal 1, log.turn
    assert_equal "move", log.action
    assert_equal "Moved north", log.result
  end
end
