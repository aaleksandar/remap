Rails.application.routes.draw do
  # Health check
  get "up" => "rails/health#show", as: :rails_health_check

  # Static pages
  root "pages#home"
  get "about", to: "pages#about"
  get "privacy", to: "pages#privacy"
  get "terms", to: "pages#terms"

  # Authentication (OmniAuth)
  get "/auth/:provider/callback", to: "sessions#create"
  get "/auth/failure", to: "sessions#failure"
  delete "/signout", to: "sessions#destroy", as: :signout

  # Dashboard (authenticated)
  get "dashboard", to: "dashboard#show"
  get "dashboard/active_imports", to: "dashboard#active_imports"

  # Imports
  resources :imports, only: [:new, :create, :show]

  # Lists management
  resources :lists, only: [:index, :show, :edit, :update, :destroy] do
    member do
      patch :toggle_visibility
    end
  end

  # Settings
  resource :settings, only: [:show, :update, :destroy]

  # Public profiles (must be last - catch-all for usernames)
  get ":username", to: "profiles#show", as: :profile, constraints: { username: /[a-z0-9_]+/ }
  get ":username/:list_slug", to: "profiles#list", as: :profile_list, constraints: { username: /[a-z0-9_]+/ }
end
