Rails.application.routes.draw do
  if Rails.env.test?
    get 'test_support/login/:id', to: 'test_support/sessions#create'
  end

  get "up" => "rails/health#show", as: :rails_health_check

  root 'website#show'
  post 'register', to: 'website/auth#register'
  post 'login', to: 'website/auth#login'
  delete 'logout', to: 'website/auth#logout'
  resources :courses, only: %i[index show] do
    post :enroll, on: :member

    resources :lessons, only: :show do
      patch :progress, on: :member, action: :update_progress

      resources :questions, only: [] do
        post :answer, on: :member, to: 'lesson_answers#create'
      end
    end
  end

  namespace :api do
    namespace :v1 do
      devise_for :users, skip: :all

      post "auth/register", to: "auth#register"
      post "auth/login", to: "auth#login"
      delete "auth/logout", to: "auth#logout"
      get 'dashboard', to: 'dashboard#show'
      post 'tutor/ask', to: 'tutor#create'
      get 'tutor/logs/:id', to: 'tutor#show'
      get 'tutor/usage', to: 'tutor#usage'
      get 'tutor/history', to: 'tutor#history'

      namespace :admin do
        get 'dashboard', to: 'dashboard#show'
        get 'courses/:id/analytics', to: 'courses#show'
        get 'students/:id/details', to: 'students#show'
        resources :users, only: %i[index create]
        resources :ai_model_settings, only: :index do
          patch :activate, on: :member
        end
        resources :payment_gateway_settings, only: %i[index create] do
          patch :activate, on: :member
        end
        resources :vouchers, only: %i[index create]
      end

      resources :subscriptions, only: %i[create update destroy]
      post 'courses/:id/purchase', to: 'purchases#create'
      post 'webhooks/:provider', to: 'webhooks#create'
      resource :skill_profile, only: :show
      get 'lessons/:id/adaptive', to: 'adaptive#show'
      get 'courses/:id/certificate', to: 'certificates#show'
      get 'certificates/verify/:uid', to: 'certificates#verify'

      resources :courses do
        post :generate, on: :member
        post :enroll, to: 'enrollments#create', on: :member
        get :progress, to: 'progress#show', on: :member
        get :schedule, to: 'accountability#show', on: :member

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

      resources :enrollments, only: %i[index update]
      resource :streaks, only: :show, controller: 'streaks'
      resources :weaknesses, only: :index do
        collection do
          get 'by_course/:course_id', action: :by_course
        end
      end
      get 'weaknesses/:topic/remediation', to: 'remediations#show'
      resources :lessons, only: [] do
        resource :progress, only: :update, controller: 'lesson_progresses'
      end
    end
  end

  get 'dashboard', to: 'dashboard#show'
  patch 'dashboard/theme', to: 'dashboard#update_theme'
  get 'tutor', to: 'tutor#show'
  get 'certificates', to: 'certificates#index'
  namespace :admin do
    get 'dashboard', to: 'dashboard#show'
    resources :certificates, only: :index
    resources :courses do
      get :editor_state, on: :member
      post :generate_draft, on: :member
      patch :publish, on: :member
    end
    resources :users, only: :index
    resources :vouchers, only: :index
    resources :ai_model_settings, only: :index
  end
end
