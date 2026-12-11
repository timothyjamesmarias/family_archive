source "https://rubygems.org"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1.3"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use postgresql as the database for Active Record
gem "pg", "~> 1.7"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Bundle JavaScript and CSS with Vite [https://vite-ruby.netlify.app]
gem "vite_rails"
# Turbo Drive/Frames/Streams for server-rendered pages [https://turbo.hotwired.dev]
gem "turbo-rails"

# Authentication [https://github.com/heartcombo/devise]
gem "devise"

# Web dashboard for Solid Queue jobs, mounted under /admin/jobs
gem "mission_control-jobs"

# Sanitizes article HTML written by the admin editor before it is stored
gem "rails-html-sanitizer"

# Encapsulated, testable view components for the design system [https://viewcomponent.org]
gem "view_component"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
# gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Use the database-backed adapters for Rails.cache, Active Job, and Action Cable
gem "sqlite3", ">= 2.1"
gem "solid_cache"
gem "solid_queue"
gem "solid_cable"

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem "thruster", require: false

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
gem "image_processing", "~> 2.3"
# image_processing 2.x no longer pulls in a backend; Active Storage variants use libvips.
gem "ruby-vips", require: false # loaded on demand by Active Storage, so boot works without libvips

# Outbound HTTP (Google Cloud Vision for automatic transcription)
gem "faraday", "~> 2.14"

# S3 storage for Active Storage in production (Render's disk is ephemeral)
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
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"

  # Open sent mail in the browser instead of delivering it
  gem "letter_opener"
end

group :test do
  # Use system testing [https://guides.rubyonrails.org/testing.html#system-testing]
  gem "capybara"
  gem "selenium-webdriver"
end

gem "reactionview", "~> 0.6.1", groups: [ :development, :test ]

gem "lexxy", "~> 1.0"
