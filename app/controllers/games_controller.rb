class GamesController < ApplicationController
  def show
    @game = Game.order(updated_at: :desc).first
  end

  def create
    Game.in_progress.destroy_all
    @game = Games::Setup.call
    Games::FogService.call(@game)
    redirect_to root_path
  end

  def start_agent
    @game = Game.in_progress.last
    if @game && !@game.agent_running?
      game = @game
      Thread.new do
        Rails.application.executor.wrap do
          Games::Agent.call(game)
        end
      rescue => e
        Rails.logger.error("[GamesController] Agent thread error: #{e.class}: #{e.message}")
        Rails.logger.error(e.backtrace.first(5).join("\n"))
        game.reload.update!(agent_running: false)
      end
      redirect_to root_path, notice: "AI agent started!"
    else
      redirect_to root_path, alert: "No game in progress or agent already running."
    end
  end

  def stop_agent
    @game = Game.in_progress.last
    if @game&.agent_running?
      @game.update!(agent_running: false)
      redirect_to root_path, notice: "AI agent stopped."
    else
      redirect_to root_path, alert: "No agent is running."
    end
  end

  def restart_agent
    @game = Game.in_progress.last
    if @game
      @game.update!(agent_running: false)
      sleep(1) # let the old agent loop break
      game = @game
      Thread.new do
        Rails.application.executor.wrap do
          Games::Agent.call(game)
        end
      rescue => e
        Rails.logger.error("[GamesController] Agent thread error: #{e.class}: #{e.message}")
        Rails.logger.error(e.backtrace.first(5).join("\n"))
        game.reload.update!(agent_running: false)
      end
      redirect_to root_path, notice: "AI agent restarted!"
    else
      redirect_to root_path, alert: "No game in progress."
    end
  end

  def move
    @game = Game.in_progress.last
    if @game
      Games::MoveService.call(@game, params[:direction])
    end
    head :ok
  end

  def destroy
    Game.destroy_all
    redirect_to root_path, notice: "Game has been reset."
  end
end
