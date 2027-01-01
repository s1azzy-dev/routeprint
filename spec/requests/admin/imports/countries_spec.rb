# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Admin country imports", type: :request do
  let(:raw_token) { SecureRandom.urlsafe_base64(48) }
  let(:user) { create(:user, role:) }
  let(:role) { "admin" }
  let(:settings) { ApplicationConfig.config.imports.countries }
  let!(:session) { create(:user_session, user:, token_digest: UserSession.digest_token(raw_token)) }
  let!(:country_source) { create(:imports_source, key: settings.source_key, provider_key: "routeprint", dataset_key: "country_catalog", target_kind: "country") }

  before { set_session_cookie(raw_token) }

  describe "GET /admin/imports/countries" do
    let!(:run) do
      create(
        :imports_run,
        source: country_source,
        params: { "ourairports_source_url" => "https://example.test/countries.csv", "cldr_release" => "48.2.1",
          "parser_versions" => { "ourairports" => "1", "cldr" => "2", "extra" => "hidden" }, "secret" => "hidden" }
      )
    end

    it "shows country source history with only allowlisted parameters" do
      get admin_imports_countries_path

      expect(response).to have_http_status(:ok)
      expect(inertia.component).to eq("Admin/Imports/Countries/Index")
      expect(inertia.props[:runs]).to contain_exactly(hash_including(id: run.id, sourceKey: country_source.key))
      expect(inertia.props[:runs].first[:parameters].symbolize_keys).to eq(
        ourairportsSourceUrl: "https://example.test/countries.csv", cldrRelease: "48.2.1",
        ourairportsParserVersion: "1", cldrParserVersion: "2"
      )
    end

    context "with more than one page of history" do
      before do
        create_list(:imports_run, 25, source: country_source, status: "succeeded")
        create(:imports_run, source: create(:imports_source), status: "succeeded")
      end

      it "returns only the remaining country run on the second page" do
        get admin_imports_countries_path(page: 2)

        expect(inertia.props[:runs].pluck(:id)).to eq([ run.id ])
        expect(inertia.props.dig(:pagination, :currentPage)).to eq(2)
      end
    end

    it "supplies the shared pending and problem labels" do
      get admin_imports_countries_path

      expect(inertia.props.dig(:copy, :timestamps, :pending)).to eq("Not finished")
      expect(inertia.props.dig(:copy, :progress)).to include(failed: "failed", issues: "issues")
      expect(inertia.props.dig(:navigation, :sections)).to include(
        hash_including(items: include(hash_including(key: "import_countries", current: true)))
      )
    end

    context "when the user is a member" do
      let(:role) { "member" }

      it "redirects to the public home page" do
        get admin_imports_countries_path

        expect(response).to redirect_to(root_path)
      end
    end

    context "without a session" do
      before { cookies[:user_session_token] = "invalid-session-cookie" }

      it "redirects to sign in" do
        get admin_imports_countries_path

        expect(response).to redirect_to(sign_in_path)
      end
    end
  end

  describe "POST /admin/imports/countries" do
    include ActiveJob::TestHelper

    around do |example|
      previous_adapter = ActiveJob::Base.queue_adapter
      ActiveJob::Base.queue_adapter = :test
      clear_enqueued_jobs
      example.run
    ensure
      clear_enqueued_jobs
      ActiveJob::Base.queue_adapter = previous_adapter
    end

    it "starts one composite catalog run for the current administrator" do
      expect { post admin_imports_countries_path }.to change(Imports::Run, :count).by(1)

      expect(response).to redirect_to(admin_imports_countries_path)
      expect(flash[:notice]).to be_present
      expect(Imports::Run.last).to have_attributes(initiated_by: user, status: "queued", mode: "full")
      expect(Imports::Run.last.items).to have_attributes(count: 1)
    end

    shared_examples "a blocked refresh" do
      it "redirects with an alert and dispatches no work" do
        expect { post admin_imports_countries_path }.not_to change(Imports::Run, :count)

        expect(response).to redirect_to(admin_imports_countries_path)
        expect(flash[:alert]).to be_present
        expect(enqueued_jobs).to be_empty
      end
    end

    context "with an active country refresh" do
      before { create(:imports_run, source: country_source, status: "running") }

      it_behaves_like "a blocked refresh"
    end

    context "with a disabled country source" do
      before { country_source.update!(enabled: false) }

      it_behaves_like "a blocked refresh"
    end

    context "when the user is a member" do
      let(:role) { "member" }

      it "redirects without starting source runs" do
        expect { post admin_imports_countries_path }.not_to change(Imports::Run, :count)

        expect(response).to redirect_to(root_path)
      end
    end

    context "without a session" do
      before { cookies[:user_session_token] = "invalid-session-cookie" }

      it "redirects to sign in without starting source runs" do
        expect { post admin_imports_countries_path }.not_to change(Imports::Run, :count)

        expect(response).to redirect_to(sign_in_path)
      end
    end
  end

  private

  def set_session_cookie(token)
    request = ActionDispatch::Request.new(Rails.application.env_config)
    jar = ActionDispatch::Cookies::CookieJar.build(request, {})
    jar.signed[:user_session_token] = token
    cookies[:user_session_token] = jar[:user_session_token]
  end
end
