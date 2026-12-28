
Rails.application.routes.draw do
  root "home#index"
  get "features", to: "home#features"

  get "register", to: "registrations#new"
  post "register", to: "registrations#create"

  get "login", to: "sessions#new"
  post "login", to: "sessions#create"
  delete "logout", to: "sessions#destroy"

  resources :password_resets, only: [:new, :create, :edit, :update]

  resource :email_verification, only: [:new, :create] do
    post :resend, on: :collection
  end

  resource :login_verification, only: [:new] do
    post :verify, on: :collection
    post :resend, on: :collection
  end

  resource :password_recovery, only: [:new, :create] do
    post :verify, on: :collection
    post :resend, on: :collection
    get :edit, on: :collection
    patch :update, on: :collection
  end

  resources :businesses, only: [:index, :new, :create, :edit, :update] do
    resources :categories, only: [:index, :new, :create, :edit, :update, :destroy]
    resources :suppliers, only: [:index, :new, :create, :edit, :update] do
      member do
        patch :archive
        patch :restore
      end
    end

    resources :purchases, only: [:index, :new, :create, :show] do
      resources :supplier_payments, only: [:create]
      resources :purchase_receipts, only: [:create]
    end
    resources :purchasing_reports, only: [:index]
    resources :supplier_performance_reports, only: [:index]
    resources :expenses, only: [:index, :new, :create, :edit, :update] do
      member do
        patch :archive
        patch :restore
      end
    end
    resources :sales, only: [:index, :new, :create, :show] do
      resources :sale_payments, only: [:create]
    end

    resources :orders, only: [:index, :new, :create, :show, :update] do
      member do
        post :fulfil
      end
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
