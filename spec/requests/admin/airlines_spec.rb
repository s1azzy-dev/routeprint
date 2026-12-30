# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Admin airline moderation", type: :request do
  let(:raw_token) { SecureRandom.urlsafe_base64(48) }
  let(:user) { create(:user, role:) }
  let(:role) { "admin" }
  let!(:session) { create(:user_session, user:, token_digest: UserSession.digest_token(raw_token)) }
  let!(:airline) { create(:airline) }

  before { set_session_cookie(raw_token) }

  describe "GET /admin/airlines" do
    subject(:open_queue) { get admin_airlines_path }

    context "with a submitted candidate" do
      let!(:target) { create(:airline, :approved, name: airline.name) }

      before { create(:airline_submission, airline:, submitted_by_user: user) }

      it "shows pending evidence and approved matches without account details" do
        open_queue
        row = inertia.props[:rows].sole
        expect(row[:id]).to eq(airline.id)
        expect(row[:matches]).to include(hash_including(id: target.id))
        expect(row[:submission]).to include(name: airline.name, userId: user.id)
        expect(row[:submission].keys).to match_array(%w[name code country userId created])
      end
    end

    context "with more than one page" do
      before { create_list(:airline, 25) }

      it "only exposes the newest page" do
        open_queue
        expect(inertia.props[:rows].size).to eq(25)
        expect(inertia.props[:rows].pluck(:id)).not_to include(airline.id)
      end
    end

    context "when the user is a member" do
      let(:role) { "member" }

      it "denies access" do
        open_queue
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "PATCH /admin/airlines/:id" do
    subject(:review) { patch admin_airline_path(airline), params: attributes }

    let(:attributes) { { decision: "approve" } }

    it "audits approval" do
      review
      expect(airline.reload).to have_attributes(review_status: "approved", reviewed_by: user, reviewed_at: be_present)
    end

    context "with an unknown decision" do
      let(:attributes) { { decision: "publish", name: "Unexpected" } }

      it "rejects the decision without editing or reviewing the candidate" do
        expect { review }.not_to change { airline.reload.attributes }
        expect(flash[:alert]).to be_present
      end
    end

    context "with a rejection" do
      let(:attributes) { { decision: "reject" } }

      it "audits rejection" do
        review
        expect(airline.reload).to have_attributes(review_status: "rejected", reviewed_by: user, reviewed_at: be_present)
      end
    end

    context "with a correction" do
      let(:attributes) { { decision: "edit", name: "New", code: "BA", operational_status: "active" } }
      let!(:evidence) { create(:airline_submission, airline:) }

      it "corrects a submission without changing the audit" do
        review
        expect(airline.reload.name).to eq("New")
        expect(airline.designators.sole.code).to eq("BA")
        expect(evidence.reload.submitted_name).not_to eq("New")
      end
    end

    context "with a malformed designator" do
      let(:attributes) { { decision: "edit", name: "New", code: "B!", operational_status: "active" } }

      it "rejects the correction atomically" do
        expect { review }.not_to change { airline.reload.name }
        expect(flash[:alert]).to be_present
      end
    end

    context "with a merge" do
      let(:attributes) { { decision: "merge", target_id: target.id } }
      let(:target) { create(:airline, :approved) }
      let(:detail) { create(:travel_segment).flight_detail }

      before { detail.update!(marketing_airline: airline, operating_airline: airline) }

      it "moves both references to the approved target" do
        review
        expect(airline.reload).to have_attributes(review_status: "merged", merged_into: target)
        expect(detail.reload).to have_attributes(marketing_airline: target, operating_airline: target)
      end
    end

    context "with a pending target" do
      let(:target) { create(:airline) }
      let(:attributes) { { decision: "merge", target_id: target.id } }
      let(:detail) { create(:travel_segment).flight_detail }

      before { detail.update!(marketing_airline: airline, operating_airline: airline) }

      it "keeps the original carrier" do
        expect { review }.not_to change { airline.reload.review_status }
        expect(detail.reload).to have_attributes(marketing_airline: airline, operating_airline: airline)
      end
    end

    context "with the system airline" do
      let(:airline) { create(:airline, :system_placeholder) }
      let(:attributes) { { decision: "reject" } }

      it "refuses rejection" do
        expect { review }.not_to change { airline.reload.review_status }
        expect(flash[:alert]).to be_present
      end
    end

    context "when the administrator is suspended" do
      before { user.update!(status: "suspended") }

      it "denies the request before review" do
        expect { review }.not_to change { airline.reload.review_status }
        expect(response).to redirect_to(sign_in_path)
      end
    end

    context "without a session" do
      before { cookies[:user_session_token] = "" }

      it "denies guests" do
        expect { review }.not_to change { airline.reload.review_status }
        expect(response).to redirect_to(sign_in_path)
      end
    end

    context "when the user is a member" do
      let(:role) { "member" }

      it "denies members" do
        expect { review }.not_to change { airline.reload.review_status }
        expect(response).to redirect_to(root_path)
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
