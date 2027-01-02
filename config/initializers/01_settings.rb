# frozen_string_literal: true

require_relative "../configs/boot_config"
require_relative "../configs/application_config"

environment_name = Rails.env.to_s
default_database_user = Rails.env.production? ? "routeprint" : "postgres"

BootConfig.configure do |config|
  config.system.ci = ENV.fetch("CI", false)

  config.server.rails_max_threads = ENV.fetch("RAILS_MAX_THREADS", 5)
  config.server.port = ENV.fetch("PORT", 3000)
  config.server.pidfile = ENV["PIDFILE"]
  config.server.solid_queue_in_puma = ENV.fetch("SOLID_QUEUE_IN_PUMA", false)

  config.jobs.concurrency = ENV.fetch("JOB_CONCURRENCY", 1)
  config.logging.level = ENV.fetch("RAILS_LOG_LEVEL", :info)

  config.database.pool = ENV.fetch("DB_POOL", ENV.fetch("RAILS_MAX_THREADS", 5))
  config.database.max_connections = ENV.fetch("DB_MAX_CONNECTIONS", 5)
  config.database.host = ENV.fetch("DB_HOST", "localhost")
  config.database.port = ENV.fetch("DB_PORT", 5432)
  config.database.username = ENV.fetch("DB_USER", default_database_user)
  config.database.password = ENV.fetch("DB_PASSWORD", "postgres")
  config.database.production_password = ENV["ROUTEPRINT_DATABASE_PASSWORD"]
  config.database.name = ENV.fetch("DB_NAME", "routeprint_#{environment_name}")
  config.database.queue_name = ENV.fetch("DB_QUEUE_NAME", "routeprint_#{environment_name}_queue")
end

ApplicationConfig.configure do |config|
  config.registration.restricted = Rails.env.production?
  config.registration.email = ENV["REGISTRATION_EMAIL"]
  config.registration.admin_emails = ENV.fetch("ADMIN_EMAILS", "")

  config.urls.host = ENV.fetch("APP_HOST", "localhost")
  config.urls.port = ENV["APP_PORT"]
  config.urls.protocol = Rails.env.production? ? "https" : ENV.fetch("APP_PROTOCOL", "http")
  config.storage.service = ENV.fetch("ACTIVE_STORAGE_SERVICE", :local)
  config.imports.item_ttl_minutes = ENV.fetch("IMPORT_ITEM_TTL_MINUTES", 120)
  config.imports.ourairports.source_key = "ourairports_airports"
  config.imports.ourairports.source_url = ENV.fetch(
    "OURAIRPORTS_AIRPORTS_SOURCE_URL",
    "https://raw.githubusercontent.com/davidmegginson/ourairports-data/main/airports.csv"
  )
  config.imports.wikidata_airlines.source_key = "wikidata_airlines"
  config.imports.wikidata_airlines.endpoint_url = ENV.fetch(
    "WIKIDATA_AIRLINES_ENDPOINT_URL",
    "https://query.wikidata.org/sparql"
  )
  config.imports.wikidata_airlines.page_size = ENV.fetch("WIKIDATA_AIRLINES_PAGE_SIZE", 250)
  config.imports.wikidata_airlines.max_pages = ENV.fetch("WIKIDATA_AIRLINES_MAX_PAGES", 40)
  config.imports.countries.source_key = "country_catalog"
  config.imports.countries.ourairports_source_url = ENV.fetch(
    "OURAIRPORTS_COUNTRIES_SOURCE_URL",
    "https://raw.githubusercontent.com/davidmegginson/ourairports-data/main/countries.csv"
  )
  config.imports.countries.cldr_release = ENV.fetch("CLDR_RELEASE", "49.0.0")
  config.imports.countries.cldr_source_url_template = ENV.fetch(
    "CLDR_TERRITORIES_SOURCE_URL_TEMPLATE",
    "https://raw.githubusercontent.com/unicode-org/cldr-json/%{release}/cldr-json/cldr-localenames-full/main/%{locale}/territories.json"
  )
end
