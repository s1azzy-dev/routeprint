require "rails_helper"

RSpec.describe "Production registration", type: :request do
  let(:email) { " Owner@Example.COM " }
  let(:admin_emails) { "other@example.com, , OWNER@example.com " }
  let(:password) { SecureRandom.hex(16) }
  let(:credentials) { { email: "owner@example.com", password:, password_confirmation: password } }

  before do
    allow(ApplicationConfig.config.registration).to receive_messages(restricted: true, email:, admin_emails:)
  end

  def expect_closed(attributes, message: "Registration is currently closed.")
    expect { post sign_up_path, params: { registration: attributes }, env: { "REMOTE_ADDR" => "192.0.2.41" } }
      .not_to change { [ User.count, UserIdentity.count, UserSession.count ] }

    expect(response).to have_http_status(:unprocessable_content)
    expect(inertia.props[:formError]).to eq(message)
    expect(response.cookies["user_session_token"]).to be_blank
  end

  it "assigns admin only to the allowed normalized address and signs it in" do
    post sign_up_path, params: { registration: credentials.merge(email: " OWNER@Example.com ") }

    expect(response).to redirect_to(dashboard_path)
    expect(User.sole).to have_attributes(primary_email: "owner@example.com", role: "admin", status: "active")
    expect(UserSession.sole.user_identity).to eq(UserIdentity.sole)
    expect(response.cookies["user_session_token"]).to be_present
  end

  context "without an admin list" do
    let(:admin_emails) { "" }

    it "ignores a submitted admin role" do
      post sign_up_path, params: { registration: credentials.merge(role: "admin") }

      expect(User.sole.role).to eq("member")
    end
  end

  it "rejects another listed admin and keeps the eligible address private" do
    expect_closed(credentials.merge(email: "other@example.com"))
    expect(inertia.props.to_json.downcase).not_to include("owner@example.com")
  end

  it "rejects an ineligible address before password validation" do
    I18n.with_locale(:ru) { expect_closed({ email: "visitor@example.com" }, message: "Регистрация сейчас закрыта") }
  end

  [ nil, " " ].each do |setting|
    context "with registration email set to #{setting.inspect}" do
      let(:email) { setting }

      it "fails closed" do
        expect_closed(credentials)
      end
    end
  end

  it "keeps a suspended account from being replaced after a configuration change" do
    create(:user, status: "suspended")
    expect_closed(credentials)
  end

  it "does not disclose an existing account" do
    create(:user, primary_email: credentials[:email])
    expect_closed(credentials)
  end

  it "allows a retry after an invalid password" do
    post sign_up_path, params: { registration: credentials.merge(password: "short") }
    expect(response).to have_http_status(:unprocessable_content)
    expect(inertia.props[:formError]).not_to eq("Registration is currently closed.")
    expect(User.count).to eq(0)

    post sign_up_path, params: { registration: credentials }
    expect(response).to redirect_to(dashboard_path)
  end

  it "does not promote an existing member on sign-in" do
    user = create(:user, primary_email: credentials[:email])
    create(:user_identity, user:, **credentials)
    post sign_in_path, params: { session: credentials.slice(:email, :password) }

    expect(response).to redirect_to(root_path)
    expect(user.reload.role).to eq("member")
  end

  context "with concurrent requests", :concurrent do
    self.use_transactional_tests = false
    let(:email) { "race-#{SecureRandom.hex(8)}@example.com" }
    let(:credentials) { super().merge(email:) }

    it "creates a single identity and session and closes registration for the loser" do
      responses = concurrent_signups(credentials)
      expect(responses.map(&:status)).to contain_exactly(302, 422)
      expect(responses.find { |response| response.status == 422 }.body).to include("Registration is currently closed.")
      expect(User.sole.user_identities.sole.user_sessions.count).to eq(1)
    ensure
      User.find_by(primary_email: email)&.destroy!
    end

    def concurrent_signups(attributes)
      ready = Queue.new
      start = Queue.new
      attempts = Array.new(2) do |index|
        Thread.new do
          client = ActionDispatch::Integration::Session.new(Rails.application)
          ready << true
          start.pop
          client.post "/sign_up", params: { registration: attributes }, env: { "REMOTE_ADDR" => "192.0.2.#{50 + index}" }
          client.response
        end
      end
      2.times { ready.pop }
      2.times { start << true }
      attempts.each(&:join).map(&:value)
    end
  end
end
