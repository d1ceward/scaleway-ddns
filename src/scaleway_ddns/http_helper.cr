module ScalewayDDNS
  # Shared HTTP plumbing for the external APIs used by the updater.
  module HTTPHelper
    # Maximum time allowed to establish a connection.
    CONNECT_TIMEOUT = 10.seconds

    # Maximum time allowed to receive a response once connected.
    READ_TIMEOUT = 30.seconds

    # Number of times a request is attempted before giving up.
    MAX_ATTEMPTS = 3

    # Base delay between two attempts, multiplied by the attempt number.
    class_property retry_delay : Time::Span = 1.second

    # Executes a request against *host*, retrying transient connection failures and server errors.
    #
    # Returns a synthetic 408 response when every attempt fails to connect, so that callers only have to deal
    # with a status code.
    def self.execute(
      host : String,
      method : String,
      path : String,
      headers : HTTP::Headers? = nil,
      body : String? = nil,
    ) : HTTP::Client::Response
      attempt = 0

      loop do
        attempt += 1

        begin
          response = HTTP::Client.new(URI.new("https", host)) do |client|
            client.connect_timeout = CONNECT_TIMEOUT
            client.read_timeout = READ_TIMEOUT
            client.exec(method, path, headers, body)
          end
          return response if response.status_code < 500 || attempt >= MAX_ATTEMPTS

          Log.warn { "#{host}: HTTP #{response.status_code}, retrying (#{attempt}/#{MAX_ATTEMPTS})" }
        rescue exception : IO::Error | OpenSSL::Error
          return HTTP::Client::Response.new(408) if attempt >= MAX_ATTEMPTS

          Log.warn { "#{host}: #{exception.message}, retrying (#{attempt}/#{MAX_ATTEMPTS})" }
        end

        sleep(retry_delay * attempt)
      end
    end
  end
end
