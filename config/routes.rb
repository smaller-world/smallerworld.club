# typed: strict
# frozen_string_literal: true

Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get :up, to: "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # == Well-known
  scope controller: :well_known, path: "/.well-known" do
    get "/apple-app-site-association", action: :apple_app_site_association
  end

  # == Path configuration
  resources :path_configurations, only: :show, constraints: { id: /[\w_]+/ }

  # == Media previews
  resources :media_previews, only: [ :show ], param: :signed_id

  # == Start (for native)
  get "/start" => "start#show", as: :start

  # == Pages
  scope controller: :pages do
    root action: :landing
    get :about
    get :policies
  end
  get "/privacy" => redirect("/policies", status: 302)
  get "/terms" => redirect("/policies", status: 302)

  # == Authentication
  resource :session, only: [ :new, :destroy ]
  get "/login" => redirect("/session/new", status: 302)
  resources :phone_number_verification_requests, only: :create do
    member do
      post :verify
    end
  end

  # == Account
  resource :account, only: [ :new, :edit, :create, :update, :destroy ] do
    post :link_v1
  end
  resource :account_time_zone, path: "/account/time_zone", only: :update
  resource :account_app_visits, path: "/account/app_visits", only: :create
  post "/account/notifications/reconcile", to: "account_notifications#reconcile"
  resource :account_email_address_confirmation,
    path: "/account/email_address_confirmation",
    only: [ :show, :create ] do
    get :resend
  end

  # == Devices
  resource :device_push_token, path: "/device/push_token", only: :update do
    post :test
  end

  # == Places
  scope controller: :places, path: "/places", as: :places do
    get :dock
  end

  # == Users
  resources :user_reports, path: "/users/:user_id/reports", only: [ :new, :create ]

  # == Worlds
  # Older iOS builds use /home as the navigation root.
  # TODO (2027-01-30): Remove once the /worlds build is on the App Store.
  get "/home" => redirect("/worlds", status: 302)

  resources :worlds do
    resource :key_types_review, only: :update, controller: :world_key_types_reviews
    resources :posts, only: [ :index, :new, :create ]
    resources :post_types, only: [ :new, :create ]
    resource :post_draft, only: [] do
      post :restore
    end
  end
  resources :world_keys, path: "/worlds/:world_id/keys", only: :index
  resources :world_key_types,
    path: "/worlds/:world_id/key_types",
    only: [ :index, :new, :create ]
  resources :world_key_grants, path: "/worlds/:world_id/key_grants", only: :new
  resources :world_invitations,
    path: "/worlds/:world_id/invitations",
    only: [ :new, :create ]
  # resource :world_v1_posts_import,
  #   controller: "deprecated/world_v1_posts_imports",
  #   path: "/worlds/:world_id/v1_posts_import",
  #   only: [ :show, :create ]

  # == World Invitations
  resources :world_invitations, only: [ :show, :edit, :update, :destroy ]

  # == World Key Types
  resources :world_key_types, only: [ :edit, :update, :destroy ]

  # == World Keys
  resources :world_keys, only: [ :show, :edit, :update, :destroy ]
  resource :world_key_notifications,
    path: "/world_keys/:world_key_id/notifications",
    only: :update
  resources :world_key_world_visits,
    path: "/world_keys/:world_key_id/world_visits",
    only: :create

  # == World Key Grants
  resources :world_key_grants, only: :show, param: :grant_message do
    member do
      post :accept
      post :save
    end
  end

  # == Post Types
  resources :post_types, only: [ :edit, :update, :destroy ]

  # == Posts
  resources :posts, only: [ :show, :edit, :update, :destroy ] do
    member do
      post :favorite
      post :unfavorite
    end
    resources :reactions, only: [ :index, :create ]
    resources :reply_initiations, only: :create
  end
  resource :post_card, path: "/posts/:post_id/card", only: :show
  resources :post_reports, path: "/posts/:post_id/reports", only: [ :new, :create ]

  # == Reactions
  resources :reactions, only: :destroy

  # == Reports
  #
  # NOTE: `/reports` is reserved for the reporter-facing view of one's own
  # submitted reports. Admin moderation lives under `/admin/reports`.

  # == Reflections
  resources :reflections, param: :date, only: [ :index, :edit, :update ]

  # == Installation
  get "/install",
    to: redirect(SmallerWorld.application.install_url, status: 302),
    as: :install

  # == Contact Us
  resource :contact_request, path: "/contact", only: :create
  get "/contact", to: "contact_requests#new", as: :new_contact_request
  get "/support" => redirect("/contact", status: 302)

  # == Tools
  get "/src" => redirect(SmallerWorld.application.github_url, status: 302)
  get "/fly" => redirect(SmallerWorld.application.fly_url, status: 302)
  get "/logs" => redirect(SmallerWorld.application.logs_url, status: 302)
  get "/metrics" => redirect(SmallerWorld.application.metrics_url, status: 302)
  get "/sentry" => redirect(SmallerWorld.application.sentry_url, status: 302)
  get "/ci" => redirect(SmallerWorld.application.ci_url, status: 302)

  # == UI Docs
  if Rails.env.development?
    resources :ui_docs, path: "/ui", only: [ :index, :show ], param: :component
  end

  # == Admin
  #
  # AdminController applies the admin policy to these routes, including
  # Mission Control via its configured base controller.
  namespace :admin do
    if Rails.env.development?
      resources :users, only: :index do
        member do
          post :switch
        end
      end
    end
    mount MissionControl::Jobs::Engine, at: "/jobs"
    get "/" => "dashboards#show", as: :dashboard
    resources :reports, only: [ :index, :show ] do
      member do
        post :resolve
      end
    end
  end

  # == Testing
  if Rails.env.test? || defined?(Tapioca::Dsl::Pipeline)
    scope path: "/test", controller: :tests, as: :test do
      get "sign_in/:user_id", action: :sign_in, as: :sign_in
      if (ENV["NATIVE_TEST_SERVER"] == "1") || defined?(Tapioca::Dsl::Pipeline)
        match "notification_fixture", action: :notification_fixture, via: [ :get, :post ]
      end
    end
  end
end
