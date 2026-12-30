# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Admin airline moderation", type: :request do
  let(:raw_token) { SecureRandom.urlsafe_base64(48) }
  let(:user) { create(:user, role:) }
  let(:role) { "admin" }
  let!(:session) { create(:user_session, user:, token_digest: UserSession.digest_token(raw_token)) }

  let!(:airline) { create(:airline) }

  before { set_session_cookie(raw_token) }

  it "shows pending evidence and approved matches without account details" do
    create(:airline_submission, airline:, submitted_by_user: user)
    target = create(:airline, :approved, name: airline.name)
    get admin_airlines_path
    expect(inertia.props[:rows]).to contain_exactly(hash_including(id: airline.id,
      submission: hash_including(name: airline.name, userId: user.id),
      matches: include(hash_including(id: target.id))))
    expect(inertia.props[:rows].sole[:submission].keys).to match_array(%w[name code country userId created])
  end

  it "only exposes the newest page" do
    create_list(:airline, 25)
    get admin_airlines_path
    expect(inertia.props[:rows].size).to eq(25)
    expect(inertia.props[:rows].pluck(:id)).not_to include(airline.id)
  end

  it "corrects a submission without changing the audit" do
    evidence = create(:airline_submission, airline:)
    patch admin_airline_path(airline), params: { decision: "edit", name: "New", code: "BA", operational_status: "active" }
    expect(airline.reload.name).to eq("New")
    expect(airline.designators.sole.code).to eq("BA")
    expect(evidence.reload.submitted_name).not_to eq("New")
  end

  it "rejects malformed corrections atomically" do
    patch admin_airline_path(airline), params: { decision: "edit", name: "New", code: "B!", operational_status: "active" }
    expect(airline.reload.name).not_to eq("New")
    expect(flash[:alert]).to be_present
  end

  %w[approve reject].each do |decision|
    it "audits #{decision}" do
      patch admin_airline_path(airline), params: { decision: }
      expect(airline.reload).to have_attributes(review_status: decision == "approve" ? "approved" : "rejected",
        reviewed_by: user, reviewed_at: be_present)
    end
  end

  it "moves both references to the approved target" do
    detail = create(:travel_segment).flight_detail
    detail.update!(marketing_airline: airline, operating_airline: airline)
    target = create(:airline, :approved)
    patch admin_airline_path(airline), params: { decision: "merge", target_id: target.id }
    expect(airline.reload).to have_attributes(review_status: "merged", merged_into: target)
    expect(detail.reload).to have_attributes(marketing_airline: target, operating_airline: target)
  end

  it "refuses a pending target and a system source" do
    patch admin_airline_path(airline), params: { decision: "merge", target_id: create(:airline).id }
    expect(airline.reload.review_status).to eq("pending")
    system = create(:airline, :system_placeholder)
    patch admin_airline_path(system), params: { decision: "reject" }
    expect(system.reload.review_status).to eq("approved")
  end

  it "denies guests" do
    cookies[:user_session_token] = ""
    patch admin_airline_path(airline), params: { decision: "approve" }
    expect(response).to redirect_to(sign_in_path)
    expect(airline.reload.review_status).to eq("pending")
  end

  it "denies members" do
    user.update!(role: "member")
    get admin_airlines_path
    expect(response).to redirect_to(root_path)
    patch admin_airline_path(airline), params: { decision: "approve" }
    expect(airline.reload.review_status).to eq("pending")
  end

  private

  def set_session_cookie(token)
    request = ActionDispatch::Request.new(Rails.application.env_config)
    jar = ActionDispatch::Cookies::CookieJar.build(request, {})
    jar.signed[:user_session_token] = token
    cookies[:user_session_token] = jar[:user_session_token]
  end
end
