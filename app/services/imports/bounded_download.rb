require "net/http"

module Imports
  # Reads an already allowlisted HTTPS request without buffering oversized bodies.
  class BoundedDownload
    # @return [Dry::Monads::Result] binary contents or a download failure
    def self.call(uri:, limit:, request: Net::HTTP::Get.new(uri.request_uri))
      body = +"".b
      Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 10, read_timeout: 120) do |http|
        http.request(request) do |response|
          return Dry::Monads::Failure(code: :source_download_failed, errors: { status: [ response.code ] }) unless response.is_a?(Net::HTTPOK)

          response.ignore_eof = false
          response.read_body do |chunk|
            return Dry::Monads::Failure(code: :source_artifact_too_large, errors: {}) if chunk.bytesize > limit - body.bytesize

            body << chunk
          end
        end
      end
      Dry::Monads::Success(body)
    rescue Net::OpenTimeout, Net::ReadTimeout, SocketError, EOFError, IOError, SystemCallError
      Dry::Monads::Failure(code: :source_download_failed, errors: {})
    end
  end
end
