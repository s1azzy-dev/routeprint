Rails.application.routes.draw do
  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  root "home#show"

  get "sign_up" => "registrations#new", as: :sign_up
  post "sign_up" => "registrations#create"

  get "sign_in" => "sessions#new", as: :sign_in
  post "sign_in" => "sessions#create"
  delete "sign_out" => "sessions#destroy", as: :sign_out

  resource :password_reset, only: %i[new create edit update], path: "password-reset"

  resources :airlines, only: :create do
    get :search, on: :collection
  end

  resources :airports, only: [] do
    get :search, on: :collection
  end
  resources :flights

  namespace :admin do
    root "airports#index"
    resources :airports, only: %i[index edit update destroy], param: :place_id

    namespace :imports do
      post ":catalog/:id/finalize", to: "finalizations#create", as: :finalize, constraints: { catalog: /airports|countries/, id: /\d+/ }
      resources :airports, only: %i[index create], controller: "airports"
      resources :countries, only: %i[index create], controller: "countries"
    end
  end

  get "dashboard" => "dashboard#show", as: :dashboard
end
