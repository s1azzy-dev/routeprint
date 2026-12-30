require "rails_helper"

RSpec.describe "Password resets", type: :request do
  def capture_logs
    log = StringIO.new
    # A second tagged logger can execute the tagged Active Job block twice.
    logger = ActiveSupport::Logger.new(log)
    Rails.logger.broadcast_to(logger)
    yield
    log.string
  ensure
    Rails.logger.stop_broadcasting_to(logger)
  end

  def password_reset_params(email: "user@example.com")
    {
      password_reset: {
        email:
      }
    }
  end

  def password_reset_update_params(token: raw_token, password: "new-password-123", password_confirmation: password)
    {
      password_reset: {
        token:,
        password:,
        password_confirmation:
      }
    }
  end

  it "limits sign-in and registration independently" do
    env = { "REMOTE_ADDR" => "192.0.2.90" }
    11.times { post sign_in_path, params: { session: { email: "invalid" } }, env: }
    expect(response).to have_http_status(:too_many_requests)
    post sign_up_path, params: { registration: { email: "invalid" } }, env: env
    expect(response).not_to have_http_status(:too_many_requests)
    10.times { post sign_up_path, params: { registration: { email: "invalid" } }, env: }
    expect(response).to have_http_status(:too_many_requests)
  end

  describe "GET /password-reset/new" do
    it "renders the reset request form without exposing auth internals" do
      get new_password_reset_path

      expect(response).to have_http_status(:ok)
      expect(inertia.component).to eq("PasswordResets/New")
      expect(inertia.props.dig(:urls, :submit)).to eq(password_reset_path)
      expect(inertia.props.dig(:urls, :signIn)).to eq(sign_in_path)
      expect(inertia.props.dig(:copy, :heading)).to be_present
      expect_inertia_runtime_document!
    end
  end

  describe "POST /password-reset" do
    include_context "with Solid Queue"

    it "rejects the eleventh request before adding work" do
      env = { "REMOTE_ADDR" => "192.0.2.45" }
      10.times { post password_reset_path, params: password_reset_params, env: }
      expect(SolidQueue::Job.where(class_name: Auth::PasswordResetJob.name).count).to eq(10)
      expect { post password_reset_path, params: password_reset_params, env: }.not_to change(SolidQueue::Job, :count)
      expect(response).to have_http_status(:too_many_requests)
    end

    it "accepts the emailed link and revokes only the recipient's sessions" do
      identity = create(:user_identity, email: "user@example.com")
      create_list(:user_session, 2, user: identity.user, user_identity: identity)
      other = create(:user_session)

      request_reset(" USER@example.com ", identity.id)
      token = deliver_reset(identity)
      expect do
        patch password_reset_path, params: password_reset_update_params(token:)
      end.to change { UserSession.active.where(user: identity.user).count }.from(2).to(0)

      expect(response).to redirect_to(sign_in_path)
      expect(flash[:notice]).to eq(I18n.t("auth.password_resets.updated"))
      expect(UserSession.active.exists?(other.id)).to be(true)
      expect_reset_consumed(identity)
    end

    it "queues the same work for an unknown account without sending mail" do
      request_reset("missing@example.com", nil)
      expect { perform_queued_job("default") }.not_to change(ActionMailer::Base.deliveries, :count)
    end

    def request_reset(email, identity_id)
      expect { post password_reset_path, params: password_reset_params(email:) }.to change(SolidQueue::Job, :count).by(1)
      expect(response).to redirect_to(sign_in_path)
      expect(flash[:notice]).to eq(I18n.t("auth.password_resets.requested"))
      job = SolidQueue::Job.where(class_name: Auth::PasswordResetJob.name).sole
      expect(job.ready_execution).to be_present
      expect(job.arguments.fetch("arguments")).to eq([ identity_id ])
    end

    def deliver_reset(identity)
      expect(identity.reload.password_reset_token_digest).to be_nil
      freeze_time do
        log = capture_logs do
          expect { perform_queued_job("default") }.to change(ActionMailer::Base.deliveries, :count).by(1)
        end
        mail = ActionMailer::Base.deliveries.last
        expect(mail.to).to eq([ identity.user.primary_email ])
        link = URI.parse(mail.text_part.body.decoded.lines.map(&:strip).find { |line| line.start_with?("http") })
        expect(link.path).to eq(edit_password_reset_path)
        expect(link.fragment.present?).to be(true)
        expect(link.query).to be_nil
        expect(log.include?(Auth::PasswordResetJob.name)).to be(true)
        expect(log.include?(link.fragment)).to be(false)
        expect(identity.reload.password_reset_sent_at).to eq(Time.current)
        expect(identity.password_reset_token_digest).to eq(UserIdentity.digest_token(link.fragment))
        link.fragment
      end
    end

    def expect_reset_consumed(identity)
      expect(identity.reload.authenticate("new-password-123")).to eq(identity)
      expect(identity.password_reset_token_digest).to be_nil
      expect(identity.password_reset_sent_at).to be_nil
    end
  end

  describe "GET /password-reset/edit" do
    it "renders the reset consume form" do
      get edit_password_reset_path

      expect(response).to have_http_status(:ok)
      expect(inertia.component).to eq("PasswordResets/Edit")
      expect(inertia.props.dig(:urls, :submit)).to eq(password_reset_path)
      expect(response.headers.fetch("Content-Security-Policy")).to include("object-src 'none'")
      expect(inertia.props.dig(:urls, :signIn)).to eq(sign_in_path)
      expect(nested_keys(inertia.props)).not_to include("token", "reset_token")
      expect_inertia_runtime_document!
    end
  end

  describe "PATCH /password-reset" do
    let(:raw_token) { UserIdentity.generate_token }
    let!(:user_identity) do
      create(
        :user_identity,
        password_reset_token_digest: UserIdentity.digest_token(raw_token),
        password_reset_sent_at: 5.minutes.ago
      )
    end

    before do
      create(:user_session, user: user_identity.user, user_identity:)
      create(:user_session, user: user_identity.user, user_identity:)
    end

    it "keeps the submitted token out of Rails request logs and response data" do
      log = capture_logs { patch password_reset_path, params: password_reset_update_params(password: "short") }
      expect(log.include?("PATCH")).to be(true)
      expect(log.include?(raw_token)).to be(false)
      expect(response.body.include?(raw_token)).to be(false)
    end

    it "rejects invalid tokens with a generic response" do
      expect do
        patch password_reset_path, params: password_reset_update_params(token: "invalid-token")
      end.not_to change { UserSession.active.where(user: user_identity.user).count }

      expect(response).to have_http_status(:unprocessable_content)
      expect(inertia.component).to eq("PasswordResets/Edit")
      expect(inertia.props[:formError]).to eq(I18n.t("auth.password_resets.invalid"))
    end

    it "rejects expired tokens without changing the password" do
      user_identity.update!(password_reset_sent_at: 31.minutes.ago)

      patch password_reset_path, params: password_reset_update_params

      expect(response).to have_http_status(:unprocessable_content)
      expect(inertia.props[:formError]).to eq(I18n.t("auth.password_resets.invalid"))
      expect(user_identity.reload.authenticate("new-password-123")).to be_falsey
    end

    it "rejects passwords that do not meet policy" do
      patch password_reset_path, params: password_reset_update_params(password: "short")

      expect(response).to have_http_status(:unprocessable_content)
      expect(inertia.props[:formError]).to eq(I18n.t("auth.password_resets.invalid"))
    end
  end
end
