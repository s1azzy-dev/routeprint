namespace :admin do
  desc "Create the first administrator on an empty installation"
  task create: :environment do
    require "io/console"

    terminal = IO.console
    abort "An interactive terminal is required." unless terminal && $stdin.tty? && $stdout.tty?

    begin
      email = terminal.getpass("Email: ")
      password = terminal.getpass("Password: ")
      confirmation = terminal.getpass("Confirm password: ")
      result = Rails.logger.silence do
        Admin::CreateFirstUser.call(input: { email:, password:, password_confirmation: confirmation })
      end
    rescue Interrupt, EOFError
      abort "Cancelled."
    rescue StandardError
      # Never print exception messages or inspected credentials to a recorded terminal.
      abort "Administrator creation failed."
    end

    if result.success?
      puts "Administrator created."
    elsif result.failure[:code] == :already_initialized
      abort "An account already exists. No changes made."
    else
      abort "Check the email, password length and confirmation."
    end
  end
end
