
Rails.application.routes.draw do
  root "home#index"
  get "features", to: "home#features"

  get "register", to: "registrations#new"
  post "register", to: "registrations#create"

  get "login", to: "sessions#new"
  post "login", to: "sessions#create"
  delete "logout", to: "sessions#destroy"

  resources :businesses, only: [:new, :create] do
    resources :categories, only: [:index, :new, :create, :destroy]
    resources :sales, only: [:index, :new, :create, :show] do
      resources :sale_payments, only: [:create]
    end

    resources :products, only: [
      :index, :new, :create, :show, :edit, :update, :destroy
    ] do
      collection do
        get :archived
      end

      member do
        patch :archive
        patch :restore
      end

      resources :stock_movements, only: [:index, :new, :create]
    end
  end

  get "businesses/:id/dashboard",
      to: "business_dashboard#show",
      as: :business_dashboard
end
