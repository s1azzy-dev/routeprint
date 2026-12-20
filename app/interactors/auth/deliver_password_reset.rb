module Auth
  # Issues a short-lived reset token inside the delivery worker.
  #
  # @example
  #   Auth::DeliverPasswordReset.call(input: { identity_id: identity.id })
  # @param input [Hash] password identity identifier or nil
  class DeliverPasswordReset < ApplicationInteractor
    option :input

    class ValidationContract < ApplicationContract
      params do
        required(:identity_id).maybe(:string)
      end
    end

    def call
      user_identity = UserIdentity.password.find_by(id: input.fetch(:identity_id))
      yield issue_reset(user_identity) if user_identity

      Success()
    end

    private

    def issue_reset(user_identity)
      token = UserIdentity.generate_token
      user_identity.assign_attributes(
        password_reset_token_digest: UserIdentity.digest_token(token),
        password_reset_sent_at: Time.current
      )

      return send_email(user_identity, token) if user_identity.save

      fail_with(code: :validation_error, errors: user_identity.errors.to_hash)
    end

    def send_email(user_identity, token)
      result = safe_call { AuthMailer.password_reset(user_identity:, token:).deliver_now }
      return Success() if result.success?

      fail_with(code: :delivery_failed)
    end
  end
end
