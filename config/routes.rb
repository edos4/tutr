Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      devise_for :users, skip: :all

      post "auth/register", to: "auth#register"
      post "auth/login", to: "auth#login"
      delete "auth/logout", to: "auth#logout"

      resources :courses do
        post :generate, on: :member

        resources :course_modules, path: :modules, as: :modules do
          patch :reorder, on: :collection

          resources :lessons do
            patch :reorder, on: :collection

            resources :questions do
              post :answer, to: 'answers#create', on: :member
            end
          end
        end
      end
    end
  end
end
