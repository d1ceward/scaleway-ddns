require "../spec_helper"

describe ScalewayDDNS::CLI do
  it "shows help with -h" do
    status, output = CLIHelper.run_cli("-h")
    status.exit_code.should eq(0)
    output.should contain("Usage: scaleway-ddns")
  end

  it "shows help with --help" do
    status, output = CLIHelper.run_cli("--help")
    status.exit_code.should eq(0)
    output.should contain("Usage: scaleway-ddns")
  end

  it "shows version with -v" do
    status, output = CLIHelper.run_cli("-v")
    status.exit_code.should eq(0)
    output.should contain("version")
  end

  it "shows version with --version" do
    status, output = CLIHelper.run_cli("--version")
    status.exit_code.should eq(0)
    output.should contain("version")
  end

  it "exits with an explicit error when the secret key is missing" do
    status, output = CLIHelper.run_cli("run")
    status.exit_code.should eq(1)
    output.should contain("Empty secret key")
  end

  it "exits with an explicit error when the domain list is empty" do
    status, output = CLIHelper.run_cli("run", env: {"SCW_SECRET_KEY" => "dummy_secret"})
    status.exit_code.should eq(1)
    output.should contain("Empty domain list")
  end

  it "shows error for invalid option" do
    status, output = CLIHelper.run_cli("--notarealoption")
    status.exit_code.should eq(1)
    output.should contain("not a valid option")
  end

  {Signal::INT, Signal::TERM, Signal::HUP}.each do |signal|
    it "exits gracefully on #{signal}" do
      # No IP version enabled, so the cycle ends without any network call and the service goes to sleep.
      env = {"SCW_SECRET_KEY" => "dummy", "DOMAIN_LIST" => "example.com", "ENABLE_IPV4" => "false",
             "ENABLE_IPV6" => "false"}
      process_env = CLIHelper::PROGRAM_ENV_KEYS.to_h { |key| {key, nil.as(String?)} }.merge(env)
      process = Process.new(CLIHelper.binary, ["run"], env: process_env, output: :pipe)
      output = process.output

      until (line = output.gets).nil? || line.includes?("sleeping"); end
      process.signal(signal)

      # Kill a process that ignored the signal so that a regression fails instead of hanging the suite.
      50.times { process.terminated? ? break : sleep(0.1.seconds) }
      process.terminate(graceful: false) unless process.terminated?

      output.gets_to_end.should contain("terminating gracefully")
      process.wait.exit_code.should eq(0)
    end
  end
end
