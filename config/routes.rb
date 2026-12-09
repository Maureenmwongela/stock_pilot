Rails.application.routes.draw do

  get 'business_dashboard/show'
  root "home#index"

  get "register", to: "registrations#new"
  post "register", to: "registrations#create"

  get "login", to: "sessions#new"
  post "login", to: "sessions#create"
  delete "logout", to: "sessions#destroy"

  resources :businesses, only: [:new, :create]
  get "businesses/:id/dashboard", to: "business_dashboard#show", as: :business_dashboard
  resources :businesses, only: [:new, :create] do
    resources :categories, only: [:index, :new, :create, :destroy]
    resources :products, only: [:index, :new, :create, :show, :edit, :update, :destroy]
  end
end