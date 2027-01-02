require "rails_helper"

RSpec.describe Admin::CreateFirstUser, type: :interactor do
  subject(:result) { described_class.call(input:) }

  let(:password) { SecureRandom.hex(20) }
  let(:input) { { email: " Owner@Example.com ", password:, password_confirmation: password } }

  it "creates an active admin with a usable identity without starting a session" do
    expect { result }.to change(User, :count).by(1).and change(UserIdentity, :count).by(1)
    expect(result.value!.fetch(:user)).to have_attributes(role: "admin", status: "active", primary_email: "owner@example.com")
    expect(Auth::AuthenticateUser.call(input: input.slice(:email, :password))).to be_success
    expect(UserSession.count).to eq(0)
  end

  context "when an unrelated suspended member exists" do
    let!(:member) { create(:user, status: "suspended") }

    it "refuses provisioning without changing the existing user" do
      expect { result }.not_to change { [ User.count, member.reload.attributes, UserIdentity.count ] }
      expect(result.failure[:code]).to eq(:already_initialized)
    end
  end

  context "when confirmation fails" do
    let(:input) { super().merge(password_confirmation: SecureRandom.hex(20)) }

    it "rolls back the account" do
      expect { result }.not_to change { [ User.count, UserIdentity.count ] }
      expect(result.failure[:code]).to eq(:validation_error)
    end
  end

  context "with an invalid address" do
    let(:input) { super().merge(email: "invalid") }

    it "leaves the installation empty" do
      expect { result }.not_to change { [ User.count, UserIdentity.count ] }
      expect(result).to be_failure
    end
  end

  context "with concurrent operators", :concurrent do
    self.use_transactional_tests = false

    it "accepts only one of two distinct addresses" do
      emails = Array.new(2) { "operator-#{SecureRandom.hex(10)}@example.com" }
      results = race(emails)
      expect(results.count(&:success?)).to eq(1)
      expect(results.find(&:failure?).failure[:code]).to eq(:already_initialized)
      expect(User.sole.user_identities.sole.email).to be_in(emails)
    ensure
      User.where(primary_email: emails).destroy_all
    end

    def race(emails)
      ready = Queue.new
      start = Queue.new
      attempts = emails.map do |email|
        Thread.new do
          ActiveRecord::Base.connection_pool.with_connection do
            ready << true
            start.pop
            described_class.call(input: input.merge(email:))
          end
        end
      end
      emails.size.times { ready.pop }
      emails.size.times { start << true }
      attempts.each(&:join).map(&:value)
    end
  end
end
