require "rails_helper"

RSpec.describe ActionDispatch::Request do
  it "redacts sensitive nested request data while preserving diagnostic fields" do
    sensitive = %w[
      password email secret token api_key encrypted_data salt certificate otp ssn cvv cvc
      authorization booking_reference raw_payload signed_id flight
    ]
    params = { "page" => "2", "details" => sensitive.index_with { "synthetic" } }
    request = described_class.new(Rails.application.env_config.merge("action_dispatch.request.parameters" => params))

    expect(request.filtered_parameters).to eq(
      "page" => "2", "details" => sensitive.index_with { "[FILTERED]" }
    )
  end
end
