require "rails_helper"

RSpec.describe Admin::Imports::FinalizeRun do
  let(:admin) { create(:user, role: "admin") }
  let(:run) { create(:imports_run, created_at: 3.hours.ago) }
  let(:input) { { admin:, catalog: "airports", run_id: run.id, confirmed: true } }
  let(:recover_run) { class_double(Imports::RecoverRun) }

  it "refuses non-admin callers before invoking recovery" do
    result = described_class.call(input: input.merge(admin: create(:user)), recover_run:)
    expect(result.failure[:code]).to eq(:forbidden)
  end

  it "logs the refusal without closing a claimed run" do
    allow(Rails.logger).to receive(:info)
    allow(recover_run).to receive(:call).with(input: { run_id: run.id }).and_return(Dry::Monads::Failure(code: :worker_active))
    result = described_class.call(input:, recover_run:)
    expect(result.failure[:code]).to eq(:worker_active)
    expect(Rails.logger).to have_received(:info).with(/admin_id=#{admin.id} run_id=#{run.id} source=#{run.source.key} outcome=worker_active at=/)
  end
end
