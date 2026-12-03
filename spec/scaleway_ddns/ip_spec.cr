require "../spec_helper"

private IPIFY_V4    = "https://api.ipify.org/"
private IPIFY_V6    = "https://api6.ipify.org/"
private FALLBACK_V4 = "https://ipv4.icanhazip.com/"
private FALLBACK_V6 = "https://ipv6.icanhazip.com/"

describe ScalewayDDNS::IP do
  describe "#current_ips" do
    before_each(&->WebMock.reset)

    it "returns valid IPv4 ip" do
      WebMock.stub(:get, IPIFY_V4).to_return(status: 200, body: "127.0.0.1")
      ips = ScalewayDDNS::IP.current_ips(ipv4: true, ipv6: false)
      ips["ipv4"].should eq("127.0.0.1")
    end

    it "returns valid IPv6 ip" do
      WebMock.stub(:get, IPIFY_V6).to_return(status: 200, body: "::1")
      ips = ScalewayDDNS::IP.current_ips(ipv4: false, ipv6: true)
      ips["ipv6"].should eq("::1")
    end

    it "returns both IPv4 and IPv6 when both enabled" do
      WebMock.stub(:get, IPIFY_V4).to_return(status: 200, body: "127.0.0.1")
      WebMock.stub(:get, IPIFY_V6).to_return(status: 200, body: "::1")
      ips = ScalewayDDNS::IP.current_ips(ipv4: true, ipv6: true)
      ips["ipv4"].should eq("127.0.0.1")
      ips["ipv6"].should eq("::1")
    end

    it "returns empty hash if both disabled" do
      ips = ScalewayDDNS::IP.current_ips(ipv4: false, ipv6: false)
      ips.should be_empty
    end

    it "falls back to the next service when the first one fails" do
      WebMock.stub(:get, IPIFY_V4).to_return(status: 500)
      WebMock.stub(:get, FALLBACK_V4).to_return(status: 200, body: "127.0.0.1\n")
      ips = ScalewayDDNS::IP.current_ips(ipv4: true, ipv6: false)
      ips["ipv4"].should eq("127.0.0.1")
    end

    it "falls back to the next service when the first one returns an invalid address" do
      WebMock.stub(:get, IPIFY_V6).to_return(status: 200, body: "<html>")
      WebMock.stub(:get, FALLBACK_V6).to_return(status: 200, body: "::1\n")
      ips = ScalewayDDNS::IP.current_ips(ipv4: false, ipv6: true)
      ips["ipv6"].should eq("::1")
    end

    it "rejects an address of the wrong family" do
      WebMock.stub(:get, IPIFY_V4).to_return(status: 200, body: "::1")
      WebMock.stub(:get, FALLBACK_V4).to_return(status: 200, body: "::1")
      ips = ScalewayDDNS::IP.current_ips(ipv4: true, ipv6: false)
      ips.has_key?("ipv4").should be_false
    end

    it "omits the version when every service times out" do
      WebMock.stub(:get, IPIFY_V4).to_return(status: 408)
      WebMock.stub(:get, FALLBACK_V4).to_return(status: 408)
      ips = ScalewayDDNS::IP.current_ips(ipv4: true, ipv6: false)
      ips.has_key?("ipv4").should be_false
    end

    it "handles error for IPv6 but returns IPv4 if only IPv6 fails" do
      WebMock.stub(:get, IPIFY_V4).to_return(status: 200, body: "127.0.0.1")
      WebMock.stub(:get, IPIFY_V6).to_return(status: 500)
      WebMock.stub(:get, FALLBACK_V6).to_return(status: 500)
      ips = ScalewayDDNS::IP.current_ips(ipv4: true, ipv6: true)
      ips["ipv4"].should eq("127.0.0.1")
      ips.has_key?("ipv6").should be_false
    end

    it "handles error for IPv4 but returns IPv6 if only IPv4 fails" do
      WebMock.stub(:get, IPIFY_V4).to_return(status: 500)
      WebMock.stub(:get, FALLBACK_V4).to_return(status: 500)
      WebMock.stub(:get, IPIFY_V6).to_return(status: 200, body: "::1")
      ips = ScalewayDDNS::IP.current_ips(ipv4: true, ipv6: true)
      ips.has_key?("ipv4").should be_false
      ips["ipv6"].should eq("::1")
    end
  end
end
