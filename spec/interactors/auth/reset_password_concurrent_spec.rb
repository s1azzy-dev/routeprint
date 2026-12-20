require "rails_helper"

RSpec.describe Auth::ResetPassword, :concurrent do
  self.use_transactional_tests = false

  it "consumes a reset digest once across database connections" do
    token = UserIdentity.generate_token
    identity = create(:user_identity, password_reset_token_digest: UserIdentity.digest_token(token), password_reset_sent_at: Time.current)
    user = identity.user
    password = SecureRandom.hex(16)
    input = { token:, password:, password_confirmation: password }
    expect(attempts(input)).to contain_exactly(true, false)
  ensure
    identity&.reload&.destroy!
    user&.reload&.destroy!
  end

  def attempts(input)
    ready = Queue.new
    start = Queue.new
    threads = Array.new(2) do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ready << true
          start.pop
          described_class.call(input:).success?
        end
      end
    end
    2.times { ready.pop }
    2.times { start << true }
    threads.map(&:value)
  end
end
