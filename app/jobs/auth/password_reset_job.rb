module Auth
  class PasswordResetJob < ApplicationJob
    queue_as :default
    self.log_arguments = false

    def perform(identity_id)
      result = Auth::DeliverPasswordReset.call(input: { identity_id: })
      raise "Password reset delivery failed" if result.failure?
    end
  end
end
