# frozen_string_literal: true

module InertiaPropsHelpers
  def expect_inertia_runtime_document!
    expect(response.body).to include("Routeprint needs JavaScript")
    expect(response.body).to include('type="module"')
  end

  def nested_keys(value)
    case value
    when Hash
      value.flat_map { |key, nested_value| [ key.to_s, *nested_keys(nested_value) ] }
    when Array
      value.flat_map { |nested_value| nested_keys(nested_value) }
    else
      []
    end
  end

  def sensitive_prop_keys
    %w[
      booking_reference
      credential
      credentials
      current_user
      identity
      raw_payload
      reset_token
      seat
      session
      source_payload
      token
      user
    ]
  end
end

RSpec.configure do |config|
  config.include InertiaPropsHelpers, type: :request
end
