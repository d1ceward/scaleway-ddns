require "spec"
require "webmock"
require "../src/scaleway_ddns"

# Retries would otherwise slow every spec stubbing a server error.
ScalewayDDNS::HTTPHelper.retry_delay = 0.seconds

module CLIHelper
  # Environment variables read by the program, cleared so that the ambient
  # environment cannot influence the specs.
  PROGRAM_ENV_KEYS = %w[SCW_SECRET_KEY IDLE_MINUTES DOMAIN_LIST ENABLE_IPV4 ENABLE_IPV6]

  # Path of the CLI binary, compiled once on first use and removed when the specs exit.
  class_getter(binary : String) do
    path = File.tempname("scaleway-ddns-spec")
    status = Process.run("crystal", ["build", "-o", path, "./src/scaleway_ddns_run.cr"], error: STDERR)
    raise "Could not compile the CLI" unless status.success?

    at_exit { File.delete?(path) }
    path
  end

  # Runs the CLI in a subprocess and returns its exit status and output.
  def self.run_cli(
    *args,
    env : Hash(String, String?) = {} of String => String?,
  ) : Tuple(Process::Status, String)
    output = IO::Memory.new
    process_env = PROGRAM_ENV_KEYS.to_h { |key| {key, nil.as(String?)} }.merge(env)
    status = Process.run(binary, args.to_a, env: process_env, output: output, error: output)
    {status, output.to_s}
  end
end
