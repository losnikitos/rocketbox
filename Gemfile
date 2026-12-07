source "https://rubygems.org"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1.2"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use sqlite3 as the database for Active Record
gem "sqlite3", ">= 2.1"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem "importmap-rails"
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"
# Build JSON APIs with ease [https://github.com/rails/jbuilder]
gem "jbuilder"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Use the database-backed adapters for Rails.cache, Active Job, and Action Cable
gem "solid_cache"
gem "solid_queue"
gem "solid_cable"

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Deploy this application anywhere as a Docker container [https://kamal-deploy.org]
gem "kamal", require: false

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem "thruster", require: false

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
# image_processing 2.x treats mini_magick / ruby-vips as soft deps — keep both explicit (app uses Vips).
# require: false so CI jobs without libvips (scan_js / lint) can still boot Rails.
gem "image_processing", "~> 2.2"
gem "mini_magick", ">= 4.9.5", "< 6", require: false
gem "ruby-vips", "~> 2.2", require: false
# Active Storage S3 service (production)
gem "aws-sdk-s3", require: false

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"

  # Audits gems for known security defects (use config/bundler-audit.yml to ignore issues)
  gem "bundler-audit", require: false

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  # Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
  gem "rubocop-rails-omakase", require: false
end

group :development do
  # Preview outbound email in the browser (no SMTP) [https://github.com/ryanb/letter_opener]
  gem "letter_opener"
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"
  # Live reloading for Hotwire (HTML/CSS/Stimulus) — https://github.com/basecamp/hotwire-spark
  gem "hotwire-spark"
end

group :test do
  # Use system testing [https://guides.rubyonrails.org/testing.html#system-testing]
  gem "capybara"
  gem "selenium-webdriver"
end

gem "authentication-zero", "~> 4.0"

gem "tailwindcss-rails", "~> 4.4"

gem "heroicons", "~> 2.0"
gem "lucide-rails", "~> 0.7.4"

gem "stripe", "~> 21.0"


# Active Admin v3 (not v4). CSS via dartsass → builds/; JS via rake active_admin:build_js.
gem "activeadmin", "~> 3.5.0"
gem "dartsass-rails", "~> 0.5"
gem "sprockets", "~> 4.0", require: false # only for active_admin:build_js

gem "friendly_id", "~> 5.7"

gem "redcarpet", "~> 3.6"

gem "postmark-rails", "~> 0.22"

gem "telegram-bot-ruby", "~> 2.10"

gem "faraday", "~> 2.14"

# Rails < 8.1.4 breaks schema dump on json 3 (ruby_llm 2.1 allows it).
gem "json", "< 3"
gem "ruby_llm", "= 2.1.1"

gem "mission_control-jobs", "~> 1.3"

gem "rqrcode", "~> 3.2"

# Cron and plain-English schedules for rubrics
gem "fugit", "~> 1.11"

# Headless Chrome for rendering layer templates to PNG
gem "ferrum", "~> 0.18"

gem "data_migrate", "~> 11.3"

gem "mcp", "~> 1.12"

gem "jwt", "~> 2.10"
