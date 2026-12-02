module ScalewayDDNS
  # The IP class provides methods to retrieve the current external IP address using an API.
  class IP
    # IPv4 lookup services, tried in order until one answers with a valid address.
    IP_API_HOSTS_V4 = %w[api.ipify.org ipv4.icanhazip.com]

    # IPv6 lookup services, tried in order until one answers with a valid address.
    IP_API_HOSTS_V6 = %w[api6.ipify.org ipv6.icanhazip.com]

    # Returns a hash of enabled IP versions and their addresses, e.g. {"ipv4" => "1.2.3.4", "ipv6" => "::1"}
    def self.current_ips(ipv4 : Bool = true, ipv6 : Bool = false) : Hash(String, String)
      [
        {"ipv4", ipv4, false},
        {"ipv6", ipv6, true},
      ].select { |_, enabled, _| enabled }
        .each_with_object({} of String => String) do |(label, _, v6), result|
          result[label] = current_ip(v6)
        rescue exception : IPError
          Log.warn { "Could not fetch #{label.upcase} address: #{exception.message}" }
        end
    end

    # Returns the current IP address from the first lookup service that answers with a valid one.
    private def self.current_ip(ipv6 : Bool = false) : String
      hosts = ipv6 ? IP_API_HOSTS_V6 : IP_API_HOSTS_V4

      hosts.each_with_index do |host, index|
        return fetch_ip(host, ipv6)
      rescue exception : IPError
        raise exception if index == hosts.size - 1

        Log.warn { "#{exception.message} Trying #{hosts[index + 1]}..." }
      end

      raise IPError.new("IP API: No lookup service configured")
    end

    private def self.fetch_ip(host : String, ipv6 : Bool) : String
      version = ipv6 ? "IPv6" : "IPv4"
      Log.info { "IP API: Getting current #{version} from #{host}..." }

      ip_string = ""
      elapsed_time = Time.measure do
        ip_string = parse_response(HTTPHelper.execute(host, "GET", "/"), host).strip
      end

      ip_address = Socket::IPAddress.new(ip_string, 0)
      raise Socket::Error.new("unexpected address family") if ip_address.family.inet6? != ipv6

      Log.info { "IP API: Current IP is #{ip_address.address} and took #{elapsed_time.total_seconds}s" }
      ip_address.address
    rescue Socket::Error
      raise IPError.new("IP API: Invalid #{ipv6 ? "IPv6" : "IPv4"} address from #{host}.")
    end

    private def self.parse_response(response : HTTP::Client::Response, host : String) : String
      return response.body if response.status_code == 200

      error_message = case response.status_code
                      when 408
                        "IP API: Timeout error from #{host}, please check your internet connection."
                      else
                        "IP API: Unknown error from #{host} (HTTP #{response.status_code})."
                      end
      raise IPError.new(error_message)
    end
  end
end
