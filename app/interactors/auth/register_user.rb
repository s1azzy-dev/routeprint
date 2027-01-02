module Auth
  # Creates a user and its password identity atomically.
  #
  # @example
  #   Auth::RegisterUser.call(input: {
  #     email: "person@example.com",
  #     password: "secret",
  #     password_confirmation: "secret"
  #   })
  # @param input [Hash] registration attributes
  class RegisterUser < ApplicationInteractor
    option :input

    class ValidationContract < ApplicationContract
      params do
        required(:email).filled(:string)
        required(:password).filled(:string)
        required(:password_confirmation).filled(:string)
        optional(:locale).filled(:string)
      end
    end

    def call
      email = input.fetch(:email)
      locale = input[:locale].presence || I18n.default_locale.to_s
      credentials = input.slice(:password, :password_confirmation)

      in_transaction do
        user = yield create_user(email:, locale:)
        user_identity = yield create_password_identity(user, credentials)

        Success(user:, user_identity:)
      end
    end

    private

    def create_user(email:, locale:)
      user = User.new(primary_email: email, locale:, role: "member")

      return Success(user) if user.save

      fail_with(code: :validation_error, errors: user.errors.to_hash)
    end

    def create_password_identity(user, credentials)
      user_identity = user.user_identities.new(provider: Auth::Constants::PASSWORD, email: user.primary_email, **credentials)

      return Success(user_identity) if user_identity.save

      fail_with(code: :validation_error, errors: user_identity.errors.to_hash)
    end
  end
end
