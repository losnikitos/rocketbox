Rails.application.routes.draw do
  ActiveAdmin.routes(self)
  get  "sign_in", to: "sessions#new"
  post "sign_in", to: "sessions#create"
  get  "sign_in/otp", to: "sessions#otp", as: :sign_in_otp
  post "sign_in/otp", to: "sessions#otp_create"
  get  "sign_in/password", to: "sessions#password", as: :sign_in_password
  post "sign_in/password", to: "sessions#password_create"
  get  "sign_in/magic", to: "sessions#magic", as: :sign_in_magic
  get  "sign_in/whatsapp", to: "sessions#whatsapp", as: :sign_in_whatsapp
  post "dev_sign_in", to: "sessions#dev" if Rails.env.development?

  get  "sign_up", to: "signups#show", as: :sign_up

  resources :sessions, only: [ :index, :show, :destroy ]
  delete "sign_out", to: "sessions#destroy_current", as: :sign_out
  namespace :identity do
    resource :email,              only: [ :edit, :update ]
    resource :email_verification, only: [ :show, :create ]
  end
  root "home#index"

  # Public SMM pricing page paused (no subscriptions sold yet); keep Stripe billing internals.
  get "pricing", to: redirect("/", status: 301), as: :pricing

  # Legacy public guide URLs → vertical-scoped paths (SEO 301s).
  # Guides index is gone (cover lives on the vertical hub); fall back to the hub.
  get "guides", to: redirect("/#{Vertical::DEFAULT_SLUG}", status: 301)
  get "guides/:slug", to: redirect(status: 301) { |params, _|
    guide = Guide.find_by(slug: params[:slug])
    format = params[:format].presence
    suffix = format && format != "html" ? ".#{format}" : ""
    if guide
      "/#{guide.vertical_slug}/guides/#{guide.slug}#{suffix}"
    else
      "/#{Vertical::DEFAULT_SLUG}"
    end
  }
  get "guides/:guide_slug/:slug", to: redirect(status: 301) { |params, _|
    guide = Guide.find_by(slug: params[:guide_slug])
    format = params[:format].presence
    suffix = format && format != "html" ? ".#{format}" : ""
    if guide
      "/#{guide.vertical_slug}/guides/#{guide.slug}/#{params[:slug]}#{suffix}"
    else
      "/#{Vertical::DEFAULT_SLUG}"
    end
  }

  # Legacy marketing URLs → vertical hubs (kept slugs only; dropped niches 404).
  get "use-cases/:slug", to: redirect { |params, _| "/#{params[:slug]}" },
    constraints: { slug: Vertical::SLUG_CONSTRAINT }

  resources :documents, only: [ :show ], param: :slug



  # Customer portal at /app (landing page stays at /)
  scope :app do
    get "/", to: redirect(path: "/app/recent"), as: :app

    resources :library_media, only: %i[create update destroy], path: "library/media"

    scope path: "library", module: :accounts do
      get "media/:id", to: "library#show", as: :library_item
      get "(:root(/:child))", to: "folders#show", as: :library_folders
      post "(:root)", to: "folders#create"
      patch ":root(/:child)", to: "folders#update"
      delete ":root(/:child)", to: "folders#destroy"
    end

    scope path: "instagram", module: :accounts, as: :instagram do
      get "profile", to: "instagram#show"
      delete "profile", to: "instagram#destroy"
      post "profile/link", to: "instagram#link", as: :profile_link
    end

    scope module: :accounts do
      get "recent", to: "recent#show", as: :recent
      get "calendar", to: "calendar#show", as: :calendar
      resources :rubrics, path: "schedule", except: :show do
        resources :posts, controller: "rubric_posts", only: %i[show create destroy] do
          post :publish, on: :member
        end
      end
      resource :business, only: [ :show, :update ], controller: "business"
      resources :services, except: :show
      resources :prompts, except: %i[index show]
      resources :layers, only: %i[index show] do
        get :canvas, on: :member
      end

      resources :transformations, only: %i[show update] do
        get "originals/:kind", action: :original, on: :collection, as: :original
      end
      resources :transformation_runs, only: [] do
        member do
          post :approve
          post :reject
        end
      end
      resources :workflows, except: :edit do
        post :run, on: :member
        post :copy, on: :member
        resources :runs, only: %i[create destroy], controller: "workflow_runs"
      end
      resources :tags, only: :create
      resources :jobs, only: %i[index create]
      resources :links, only: %i[index create show destroy] do
        resources :crawls, only: :create do
          patch :apply, on: :member
        end
        resources :suggestions, only: [] do
          member do
            patch :apply
            patch :reject
          end
        end
      end
      resources :reviews, only: %i[index update destroy]
      resource :subscription, only: [ :show ]
      get "whatsapp", to: "whatsapp#show", as: :whatsapp
      post "whatsapp", to: "whatsapp#create"
      delete "whatsapp", to: "whatsapp#destroy"
      get "onboarding/:tab", to: "onboarding#show", as: :onboarding, tab: /steps|media/, defaults: { tab: "steps" }
      post "onboarding/reset", to: "onboarding#reset", as: :onboarding_reset
      post "onboarding/ask", to: "onboarding#ask", as: :onboarding_ask
      post "onboarding/dashboard_link", to: "onboarding#dashboard_link", as: :onboarding_dashboard_link
      get "admin", to: "admin#show", as: :admin
      get "transcript", to: "transcript#show", as: :transcript
      get "storybook", to: "storybook#index", as: :storybook
      get "storybook/:page", to: "storybook#show", as: :storybook_page,
        constraints: { page: Regexp.union(%w[home] + Vertical::SLUGS) }
    end

    scope path: "subscription", as: "subscription" do
      post "checkout", to: "accounts#checkout"
      post "portal", to: "accounts#portal"
      patch "status", to: "accounts#subscription_status"
    end

    scope path: "profile", as: "profile", module: :accounts do
      resource :settings, only: [ :show, :update, :destroy ] do
        post :reset
      end
      get "instagram/authorize", to: "instagram_authorizations#new", as: :instagram_authorize
      get "instagram/callback", to: "instagram_authorizations#callback", as: :instagram_callback
      post "instagram/refresh", to: "instagram_authorizations#refresh", as: :instagram_refresh
    end
  end

  # Admin Studio — scoped by vertical (/studio/barbershops/..., /studio/language-schools/...).
  get "studio", to: "studio/homes#show", as: :studio
  get "studio/:vertical", to: "studio/verticals#show", as: :studio_vertical,
    constraints: { vertical: Vertical::SLUG_CONSTRAINT }

  scope path: "studio/:vertical", module: :accounts, constraints: { vertical: Vertical::SLUG_CONSTRAINT } do
    resources :media_banks, path: "media_bank", only: %i[index show create update destroy]
    resources :articles, only: %i[index show destroy], param: :slug
    resources :studio_guides, path: "guides", only: %i[index show], param: :slug, controller: "guides" do
      get ":chapter_slug", to: "guide_chapters#show", as: :chapter, on: :member
      get ":chapter_slug/rules/:number", to: "guide_rules#show", as: :chapter_rule, on: :member
    end
    resources :posts do
      member do
        get :canvas
        post :render, action: :render_video
      end
      resources :transitions, only: %i[update destroy], controller: "post_transitions", param: :position
    end
    resources :presets, only: :show, param: :slug do
      member do
        get "stickers/:sticker", action: :sticker, as: :sticker
      end
    end
    resources :post_renders, only: :show
  end

  post "stripe/webhook", to: "stripe_webhooks#create"
  post "telegram/webhook", to: "telegram_webhooks#create"
  get  "whatsapp/webhook", to: "whatsapp_webhooks#show"
  post "whatsapp/webhook", to: "whatsapp_webhooks#create"

  # Guest magic-link subscribe (helpers: new_subscribe_path / subscribe_path)
  resource :subscription, only: %i[new create], as: :subscribe
  get "subscription/thanks", to: "subscriptions#thanks", as: :subscription_thanks
  get "subscription/access", to: "subscriptions/accesses#show", as: :subscription_access

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Public vertical hubs last among marketing paths so /app, /studio, auth, etc. win first.
  # One guide per vertical: cover on the hub; deep links keep /:vertical/guides/:slug.
  scope path: ":vertical", constraints: { vertical: Vertical::SLUG_CONSTRAINT } do
    get "guides", to: redirect(status: 301) { |params, _| "/#{params[:vertical]}" }, as: :vertical_guides
    get "guides/:slug", to: "guides#show", as: :vertical_guide
    get "guides/:guide_slug/:slug", to: "guide_chapters#show", as: :vertical_guide_chapter
  end

  # Audit landing + quiz nest under the vertical hub (barbershops only for v1).
  constraints vertical: Regexp.union(BusinessAudit::VERTICAL_SLUGS) do
    get ":vertical/audit", to: "audits#show", as: :vertical_audit
    get ":vertical/audit/quiz", to: "audit_quizzes#show", as: :vertical_audit_quiz, defaults: { step: "business" }
    get ":vertical/audit/quiz/:step", to: "audit_quizzes#show", as: :vertical_audit_quiz_step,
      constraints: { step: Regexp.union(AuditQuizzesController::STEPS) }
    patch ":vertical/audit/quiz/:step", to: "audit_quizzes#update",
      constraints: { step: Regexp.union(AuditQuizzesController::STEPS) }
    post ":vertical/audit/quiz/submit", to: "audit_quizzes#submit", as: :vertical_audit_quiz_submit
  end

  get ":vertical", to: "verticals#show", as: :vertical,
    constraints: { vertical: Vertical::SLUG_CONSTRAINT }

  constraints ->(request) { Session.find_by(id: request.cookie_jar.signed[:session_token])&.user&.admin? } do
    mount MissionControl::Jobs::Engine, at: "/jobs"
  end

  # OAuth authorization server for Studio MCP (Cursor etc. paste https://rocketbox.plus/mcp).
  get ".well-known/oauth-authorization-server", to: "mcp/oauth/metadata#authorization_server"
  get "oauth/authorize", to: "mcp/oauth/authorizations#new", as: :oauth_authorize
  post "oauth/authorize", to: "mcp/oauth/authorizations#create"
  post "oauth/token", to: "mcp/oauth/tokens#create"
  post "oauth/register", to: "mcp/oauth/registrations#create"

  # Studio MCP over Streamable HTTP. Built once at boot (routes load after autoloading is ready).
  mcp_server = MCP::Server.new(
    name: "rocketbox_studio",
    title: "Rocketbox Studio",
    version: "1.0.0",
    instructions: "CRUD tools for Rocketbox Studio guides, media bank, posts, and scenes, scoped by vertical. Call set_vertical (barbershops or language-schools) once per session; optional vertical= overrides a call. Also run_ruby: full production rails-runner eval (no dry-run; mutates live data; audited). Admin OAuth required.",
    tools: McpTools::Registry.tools
  )
  mcp_transport = MCP::Server::Transports::StreamableHTTPTransport.new(
    mcp_server,
    stateless: true,
    serve_subscriptions_listen: false,
    token_verifier: McpTokenVerifier.new,
    required_scopes: McpAuth.scopes_supported,
    resource_metadata: McpAuth.resource_metadata,
    allowed_origins: :any,
    allowed_hosts: [ "rocketbox.plus", "dev.rocketbox.plus", "localhost", "127.0.0.1", "www.example.com" ]
  )
  mount mcp_transport => "/mcp"
end
