require "open3"
require "rails_helper"

RSpec.describe "Production registration", type: :request do
  it "serves sign-in without a registration URL and rejects both sign-up methods" do
    env = { "RAILS_ENV" => "production", "SECRET_KEY_BASE_DUMMY" => "1", "DB_HOST" => "127.0.0.1",
            "APP_HOST" => "app.example.com", "DATABASE_URL" => nil, "QUEUE_DATABASE_URL" => nil,
            "REGISTRATION_EMAIL" => "owner@example.com", "ADMIN_EMAILS" => "owner@example.com" }
    output, diagnostics, status = Open3.capture3(env, RbConfig.ruby, "-r./config/environment", "-e", probe)

    expect(status).to be_success, diagnostics.lines.first.to_s.slice(0, 180)
    expect(output.lines.last.strip).to eq("[200, nil, 404, 404]")
  end

  def probe
    <<~'RUBY'
      client = ActionDispatch::Integration::Session.new(Rails.application)
      client.https!
      client.host! ENV.fetch("APP_HOST")
      sign_in = client.get("/sign_in", headers: { "X-Inertia" => "true", "X-Inertia-Version" => ViteRuby.digest })
      abort "sign-in status #{sign_in}" unless sign_in == 200
      link = JSON.parse(client.response.body).fetch("props").fetch("urls").fetch("signUp")
      puts [sign_in, link, client.get("/sign_up"), client.post("/sign_up")].inspect
    RUBY
  end
end
