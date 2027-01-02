require "rails_helper"
require "open3"
require "pty"
require "timeout"

RSpec.describe "admin:create", type: :task do
  self.use_transactional_tests = false

  let(:email) { "operator-#{SecureRandom.hex(10)}@example.com" }
  let(:password) { SecureRandom.hex(20) }

  after { User.find_by(primary_email: email)&.destroy! }

  it "requires a terminal and refuses piped credentials" do
    output, status = Open3.capture2e("bin/rails", "admin:create", stdin_data: "#{email}\n#{password}\n#{password}\n")
    expect(status).not_to be_success
    expect(output).to include("interactive terminal")
    expect(User.exists?(primary_email: email)).to be(false)
  end

  it "hides input and rejects a second attempt without replacing the password" do
    expect(run_task(password)).to be(true)
    expect(run_task(SecureRandom.hex(20))).to be(false)
    expect(User.find_by!(primary_email: email)).to be_admin
    expect(Auth::AuthenticateUser.call(input: { email:, password: })).to be_success
  end

  it "cancels without creating a user when interrupted during password entry" do
    PTY.spawn("bin/rails", "admin:create") do |reader, writer, pid|
      Timeout.timeout(20) do
        transcript = +""
        transcript << reader.readpartial(1024) until transcript.include?("Email: ")
        writer.puts(email)
        transcript << reader.readpartial(1024) until transcript.include?("Password: ")
        Process.kill("INT", pid)
        expect(Process.wait2(pid).last).not_to be_success
      end
    end
    expect(User.exists?(primary_email: email)).to be(false)
  end

  def run_task(secret)
    PTY.spawn("bin/rails", "admin:create") do |reader, writer, pid|
      transcript = +""
      Timeout.timeout(20) do
        [ [ "Email: ", email ], [ "Password: ", secret ], [ "Confirm password: ", secret ] ].each do |prompt, value|
          transcript << reader.readpartial(1024) until transcript.include?(prompt)
          writer.puts(value)
        end
        drain(reader, transcript)
        _, status = Process.wait2(pid)
        expect(transcript.include?(secret) || transcript.include?(email)).to be(false)
        return status.success?
      end
    end
  end

  def drain(reader, transcript)
    loop { transcript << reader.readpartial(1024) }
  rescue EOFError, Errno::EIO
    # PTYs signal process exit with EOF on macOS and EIO on Linux.
  end
end
