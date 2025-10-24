source "https://rubygems.org"

ruby "3.2.2"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 7.1.5", ">= 7.1.5.2"

# The original asset pipeline for Rails [https://github.com/rails/sprockets-rails]
gem "sprockets-rails"

# Use postgresql as the database for Active Record
gem "pg", "~> 1.1"

# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"

# Bundle and transpile JavaScript [https://github.com/rails/jsbundling-rails]
gem "jsbundling-rails"

# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"

# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"

# Bundle and process CSS [https://github.com/rails/cssbundling-rails]
gem "cssbundling-rails"

# Build JSON APIs with ease [https://github.com/rails/jbuilder]
gem "jbuilder"

# Use Redis adapter to run Action Cable in production
gem "redis", ">= 4.0.1"

# Background job processing
gem "sidekiq", "~> 7.0"

# Use Kredis to get higher-level data types in Redis [https://github.com/rails/kredis]
# gem "kredis"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
# gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Environment variables management
gem "dotenv-rails", groups: [:development, :test]

# HTTP client for API requests with retry middleware
gem "faraday", "~> 2.7"
gem "faraday-retry", "~> 2.2"

# JSON API serialization
gem "jsonapi-serializer", "~> 2.2"

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
# gem "image_processing", "~> 1.2"

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ]

  # RSpec testing framework
  gem "rspec-rails", "~> 7.0"

  # Fixtures replacement with factories
  gem "factory_bot_rails", "~> 6.4"

  # Fake data generation
  gem "faker", "~> 3.2"

  # HTTP request stubbing
  gem "webmock", "~> 3.19"

  # Code coverage analysis
  gem "simplecov", "~> 0.22", require: false

  # Test performance profiling
  gem "rspec-benchmark", "~> 0.6"
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"

  # Code quality and linting
  gem "rubocop-rails", "~> 2.22", require: false
  gem "rubocop-rspec", "~> 2.25", require: false
  gem "rubocop-performance", "~> 1.19", require: false

  # Annotate models with schema information
  gem "annotate", "~> 3.2"

  # Annotate routes with controller actions
  gem "chusaku", "~> 1.0", require: false

  # Add speed badges [https://github.com/MiniProfiler/rack-mini-profiler]
  # gem "rack-mini-profiler"

  # Speed up commands on slow machines / big apps [https://github.com/rails/spring]
  # gem "spring"
end

group :test do
  # Use system testing [https://guides.rubyonrails.org/testing.html#system-testing]
  gem "capybara"
  gem "selenium-webdriver"

  # Database cleaner for test isolation
  gem "database_cleaner-active_record", "~> 2.1"

  # Time-based testing helpers
  gem "timecop", "~> 0.9"

  # One-liner matchers for RSpec
  gem "shoulda-matchers", "~> 6.0"
end
