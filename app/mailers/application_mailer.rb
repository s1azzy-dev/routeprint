class ApplicationMailer < ActionMailer::Base
  default from: -> { Rails.env.production? ? ENV.fetch("MAIL_FROM") : ENV.fetch("MAIL_FROM", "from@example.com") }
  layout "mailer"
end
