module ScalewayDDNS
  class GlobalError < Exception; end

  class IPError < Exception; end

  # Raised when the Scaleway API returns an error.
  class RequestError < Exception
    # *api_message* is the explanation given by the API in the response body, appended when present.
    def initialize(@http_status : Int32, api_message : String? = nil) : Nil
      message = "Scaleway API: #{error_message_by_http_status}"
      message += " (HTTP #{@http_status}: #{api_message})" unless api_message.nil? || api_message.blank?
      super(message)
    end

    private def error_message_by_http_status : String
      case @http_status
      when 401 then "Unauthorized, please check configuration variables."
      when 403 then "Forbidden, please check that the secret key has DNS write permissions."
      when 408 then "Timeout error, please check your internet connection."
      else
        "Unknown error, please check configuration variables or report to the project issue tracker."
      end
    end
  end
end
