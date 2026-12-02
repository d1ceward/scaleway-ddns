require "../spec_helper"

describe ScalewayDDNS::HTTPHelper do
  before_each(&->WebMock.reset)

  describe ".execute" do
    it "retries a server error and returns the next successful response" do
      calls = 0
      WebMock.stub(:get, "https://example.com/").to_return do |_request|
        calls += 1
        HTTP::Client::Response.new(calls == 1 ? 503 : 200, body: "ok")
      end

      response = ScalewayDDNS::HTTPHelper.execute("example.com", "GET", "/")
      response.status_code.should eq(200)
      calls.should eq(2)
    end

    it "returns the last server error once every attempt failed" do
      calls = 0
      WebMock.stub(:get, "https://example.com/").to_return do |_request|
        calls += 1
        HTTP::Client::Response.new(500)
      end

      response = ScalewayDDNS::HTTPHelper.execute("example.com", "GET", "/")
      response.status_code.should eq(500)
      calls.should eq(ScalewayDDNS::HTTPHelper::MAX_ATTEMPTS)
    end

    it "does not retry a client error" do
      calls = 0
      WebMock.stub(:get, "https://example.com/").to_return do |_request|
        calls += 1
        HTTP::Client::Response.new(401)
      end

      ScalewayDDNS::HTTPHelper.execute("example.com", "GET", "/").status_code.should eq(401)
      calls.should eq(1)
    end
  end
end
