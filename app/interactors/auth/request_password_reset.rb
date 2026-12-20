module Auth
  # Starts a password reset flow without revealing whether an email exists.
  #
  # @example
  #   Auth::RequestPasswordReset.call(input: { email: "person@example.com" })
  # @param input [Hash] the email address requesting a reset
  class RequestPasswordReset < ApplicationInteractor
    option :input

    class ValidationContract < ApplicationContract
      params do
        required(:email).filled(:string)
      end
    end

    def call
      identity_id = UserIdentity.password.where(email: EmailNormalizer.normalize(input.fetch(:email))).pick(:id)
      Auth::PasswordResetJob.perform_later(identity_id)
      Success()
    end
  end
end
