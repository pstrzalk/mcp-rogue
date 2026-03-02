require "test_helper"

class GamesControllerTest < ActionDispatch::IntegrationTest
  test "GET / with no game shows start page" do
    get root_path
    assert_response :success
    assert_select "h1", "MCP Rogue"
    assert_select "button", "Start Game"
  end

  test "GET / with active game shows game view" do
    game = Games::Setup.call
    Games::FogService.call(game)

    get root_path
    assert_response :success
    assert_select "svg"
    assert_select "#game_board"
    assert_select "#game_stats"
    assert_select "#game_log"
  end

  test "POST /game creates a new game and redirects" do
    assert_difference "Game.count", 1 do
      post game_path
    end
    assert_redirected_to root_path

    game = Game.last
    assert game.in_progress?
    assert_equal 256, game.tiles.count
    assert_not_nil game.hero
  end

  test "POST /game destroys existing game first" do
    old_game = Games::Setup.call
    old_id = old_game.id

    post game_path
    assert_nil Game.find_by(id: old_id)
    assert_equal 1, Game.in_progress.count
  end

  test "DELETE /game destroys game and redirects" do
    Games::Setup.call

    assert_difference "Game.count", -1 do
      delete game_path
    end
    assert_redirected_to root_path
  end

  test "DELETE /game with no game still redirects" do
    delete game_path
    assert_redirected_to root_path
  end

  test "POST /game runs FogService on new game" do
    post game_path
    game = Game.last
    visible_tiles = game.tiles.where(visibility: :visible)
    assert visible_tiles.count > 0, "FogService should have made tiles visible"
  end

  test "POST /game/start_agent with active game redirects with notice" do
    game = Games::Setup.call
    Games::FogService.call(game)

    original_new = Thread.method(:new)
    thread_started = false
    Thread.define_singleton_method(:new) do |&block|
      thread_started = true
      # Don't actually run the agent in tests
    end

    post start_agent_game_path

    assert_redirected_to root_path
    assert_equal "AI agent started!", flash[:notice]
    assert thread_started, "Agent thread should have been spawned"
  ensure
    Thread.define_singleton_method(:new, original_new)
  end

  test "POST /game/start_agent with no game redirects with alert" do
    post start_agent_game_path

    assert_redirected_to root_path
    assert_equal "No game in progress or agent already running.", flash[:alert]
  end

  test "POST /game/start_agent when agent already running redirects with alert" do
    game = Games::Setup.call
    Games::FogService.call(game)
    game.update!(agent_running: true)

    post start_agent_game_path

    assert_redirected_to root_path
    assert_equal "No game in progress or agent already running.", flash[:alert]
  end
end
