# Discovery must work before a key is installed. Do not forward parser errors
# or configuration file contents to the host.
function load_server_configuration(path::String)::Dict{String,Any}
    connection = try
        FredSDK.read_configuration(path)
    catch
        return Dict("setup_error" => "Check the FRED configuration file. Set FRED_CREDENTIALS to its path and supply a 32-character API key.")
    end
    base = connection["baseurl"]
    if !(base isa String && rstrip(base, '/') == "https://api.stlouisfed.org")
        return Dict("setup_error" => "Use https://api.stlouisfed.org as the FRED server URL.")
    end
    return Dict("apikey" => connection["apikey"], "baseurl" => "https://api.stlouisfed.org")
end
