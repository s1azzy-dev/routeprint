module Admin
  # Bootstraps one administrator from a trusted operator terminal.
  #
  # @example
  #   Admin::CreateFirstUser.call(input: { email:, password:, password_confirmation: })
  # @param input [Hash] email and matching password credentials
  class CreateFirstUser < ApplicationInteractor
    option :input
    option :register_user, default: -> { Auth::RegisterUser }

    class ValidationContract < ApplicationContract
      params do
        required(:email).filled(:string)
        required(:password).filled(:string)
        required(:password_confirmation).filled(:string)
      end

      rule(:email) do
        key.failure("is invalid") unless URI::MailTo::EMAIL_REGEXP.match?(value.strip)
      end
    end

    def call
      credentials = input.slice(:email, :password, :password_confirmation)

      in_transaction do
        yield ensure_empty_installation
        account = yield register_user.call(input: credentials)
        user = account.fetch(:user)
        yield grant_admin(user)

        Success(user:)
      end
    end

    private

    def ensure_empty_installation
      # There is no first row to lock. Serialize the check with inserts until commit.
      User.connection_pool.with_connection do |connection|
        connection.execute("LOCK TABLE users IN SHARE ROW EXCLUSIVE MODE")
      end
      return fail_with(code: :already_initialized) if User.uncached { User.exists? }

      Success()
    end

    def grant_admin(user)
      return Success() if user.update(role: "admin")

      fail_with(code: :validation_error, errors: user.errors.to_hash)
    end
  end
end
