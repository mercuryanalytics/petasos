# frozen_string_literal: true

Rails.application.routes.draw do
  if Rails.env.development?
    mount Rswag::Ui::Engine => '/api-docs'
    mount Rswag::Api::Engine => '/api-docs'
  end

  # Health check for ALB target groups. No DB hit, no auth.
  get '/up', to: proc { [200, { 'Content-Type' => 'text/plain' }, ['ok']] }

  get 'test', to: 'test#hello'

  namespace :api do
    namespace :v1 do
      resources :clients do
        resources :domains
        resources :templates, only: %i[create index]

        member do
          get :orphans
          get :authorized
          post :authorize
        end
      end
      resources :projects do
        collection { get :orphans }
        member do
          get :authorized
          post :authorize
        end
      end
      resources :reports do
        collection { get :orphans }
        member do
          get :authorized
          post :authorize
        end
      end
      resources :users do
        collection do
          get :researchers
          get :me
          post :reset_password
          post :update_last_login
        end
        member do
          get :authorized
          post :scopes
          post :copy
        end
      end

      post 'verify-password-token', action: :verify, controller: 'password_reset'
      post 'resend-password-token', action: :resend, controller: 'password_reset'
      post 'reset-password', action: :create, controller: 'password_reset'
      post 'change-password', action: :update, controller: 'password_reset'

      resources :scopes, only: %i[index]
      resources :logo, only: %i[index]
    end
  end
end
