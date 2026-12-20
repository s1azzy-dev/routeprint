require "rails_helper"

RSpec.describe "Admin import finalization", type: :request do
  let(:admin) { create(:user, role: "admin") }
  let(:source) { create(:imports_source) }
  let(:run) { create(:imports_run, source:, created_at: 2.hours.ago) }
  let!(:item) { create(:imports_run_item, run:) }
  let(:path) { "/admin/imports/airports/#{run.id}/finalize" }

  it "rejects guests and non-admins" do
    post path, params: { confirmed: true }
    expect(response).to redirect_to(sign_in_path)
    authenticate_member(create(:user))
    post path, params: { confirmed: true }
    expect(response).to redirect_to(root_path)
    expect(item.reload).to be_status_queued
  end

  context "with an admin session" do
    before { authenticate_member(admin) }

    it "renders the action without testing the worker" do
      allow(SolidQueue::Job).to receive(:joins).and_call_original
      get admin_imports_airports_path
      expect(inertia.props[:runs].sole[:finalizeUrl]).to eq(path)
      expect(SolidQueue::Job).not_to have_received(:joins)
    end

    it "logs confirmed closure" do
      allow(Rails.logger).to receive(:info).and_call_original
      post path, params: { confirmed: true }
      expect(response).to redirect_to(admin_imports_airports_path)
      expect(flash[:notice]).to be_present
      expect(run.reload).to be_status_failed
      expect(item.reload.error_code).to eq("abandoned")
      expect(Rails.logger).to have_received(:info).with(/admin_id=#{admin.id} run_id=#{run.id} source=#{source.key} outcome=failed at=/)
    end

    it "rejects a repeated request and hides the action after completion" do
      2.times { post path, params: { confirmed: true } }
      expect(flash[:alert]).to be_present
      get admin_imports_airports_path
      expect(inertia.props[:runs].sole[:finalizeUrl]).to be_nil
    end

    it "requires confirmation and enforces the delay on the server" do
      post path
      expect(flash[:alert]).to be_present
      expect(item.reload).to be_status_queued
      run.update!(created_at: 1.hour.ago)
      post path, params: { confirmed: true }
      expect(flash[:alert]).to eq(I18n.t("admin.imports.finalization.too_early"))
      expect(item.reload).to be_status_queued
    end

    it "rejects the wrong catalog and finalizes from country history" do
      source.update!(key: ApplicationConfig.config.imports.countries.source_key)
      post path, params: { confirmed: true }
      expect(response).to have_http_status(:not_found)
      expect(item.reload).to be_status_queued
      get admin_imports_countries_path
      url = inertia.props[:runs].sole.fetch(:finalizeUrl)
      post url, params: { confirmed: true }
      expect(response).to redirect_to(admin_imports_countries_path)
      expect(item.reload).to be_status_failed
    end

    it "rejects malformed confirmations without querying the queue" do
      allow(SolidQueue::Job).to receive(:joins).and_call_original
      post path, params: { confirmed: "not-a-boolean" }
      expect(response).to have_http_status(:bad_request)
      expect(SolidQueue::Job).not_to have_received(:joins)
      expect(item.reload).to be_status_queued
    end

    it "reports an unavailable queue without closing the import" do
      allow(SolidQueue::Job).to receive(:joins).and_raise(ActiveRecord::ConnectionNotEstablished)
      post path, params: { confirmed: true }
      expect(flash[:alert]).to eq(I18n.t("admin.imports.finalization.queue_unavailable"))
      expect(run.reload).to be_status_queued
    end

    it "reports an active worker and leaves the run untouched" do
      allow(Imports::RecoverRun).to receive(:call).and_return(Dry::Monads::Failure(code: :worker_active))
      post path, params: { confirmed: true }
      expect(flash[:alert]).to eq(I18n.t("admin.imports.finalization.worker_active"))
      expect(run.reload).to be_status_queued
    end
  end
end
