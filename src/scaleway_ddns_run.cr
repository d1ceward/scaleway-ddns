require "./scaleway_ddns"

Log.setup_from_env
ScalewayDDNS::CLI.new
