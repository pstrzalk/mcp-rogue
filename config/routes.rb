Rails.application.routes.draw do
# Model Context Protocol
post "/mcp", to: "mcp#handle"
get  "/mcp", to: "mcp#handle"
delete "/mcp", to: "mcp#handle"
options  "/mcp", to: "mcp#handle"
  # Game routes
  resource :game, only: [ :show, :create, :destroy ] do
    post :start_agent, on: :member
    post :stop_agent, on: :member
    post :restart_agent, on: :member
    post :move, on: :member
  end
  root "games#show"

  get "up" => "rails/health#show", as: :rails_health_check
end
