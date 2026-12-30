ENV["RAILS_ENV"] = "test"

require "spec_helper"
require File.expand_path("../config/environment", __dir__)

abort("The Rails environment is running in production mode!") if Rails.env.production?

require "rspec/rails"
require "active_support/testing/time_helpers"
require "factory_bot_rails"
require "inertia_rails/rspec"
require "pundit/rspec"
require "shoulda/matchers"

Dir[Rails.root.join("spec/support/**/*.rb")].sort.each { |file| require file }

# Keep a dedicated session across schema maintenance and transactional tests.
# A non-blocking exclusive lock in the fixture writer rejects concurrent edits.
ActiveRecord::Base.connection_pool.with_connection do |connection|
  if connection.select_value("SELECT EXISTS (SELECT FROM pg_roles WHERE rolname = 'agent_test_rw' AND rolcanlogin)")
    settings = connection.raw_connection.conninfo_hash.slice(:host, :port, :user, :password, :dbname)
    guard = PG.connect(settings)
    guard.exec("SELECT pg_advisory_lock_shared(730041)")
    at_exit { guard.close unless guard.finished? }
  end
end

begin
  ActiveRecord::Migration.maintain_test_schema!
rescue ActiveRecord::PendingMigrationError => error
  abort error.to_s.strip
end

RSpec.configure do |config|
  config.include ActiveSupport::Testing::TimeHelpers
  config.fixture_paths = [ Rails.root.join("spec/fixtures") ]
  config.infer_spec_type_from_file_location!
  config.filter_rails_from_backtrace!
  config.use_transactional_fixtures = true
  config.include FactoryBot::Syntax::Methods
  config.before do
    Rails.cache.clear
  end

  config.before(:each, type: :system) do
    driven_by(:selenium, using: :headless_chrome, screen_size: [ 1440, 1000 ]) do |options|
      options.add_argument("--no-sandbox") if Process.uid.zero?
      options.add_argument("--disable-dev-shm-usage")
      options.add_argument("--lang=en-US")
      # Render the map on headless runners without a GPU.
      options.add_argument("--use-angle=swiftshader")
      options.add_argument("--enable-unsafe-swiftshader")
      options.add_argument("--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE localhost, EXCLUDE 127.0.0.1")
    end
  end

  config.after(:each, type: :system) do
    # Chrome 159 rejects the wildcard origin in Capybara 3.40's reset!.
    page.quit
  end
end

Shoulda::Matchers.configure do |config|
  config.integrate do |with|
    with.test_framework :rspec
    with.library :rails
  end
end
