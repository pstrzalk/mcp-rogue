class GamesController < ApplicationController
  def show
    @game = Game.in_progress.last
  end

  def create
    Game.in_progress.destroy_all
    @game = Games::Setup.call
    Games::FogService.call(@game)
    redirect_to root_path
  end

  def destroy
    Game.in_progress.destroy_all
    redirect_to root_path
  end
end
