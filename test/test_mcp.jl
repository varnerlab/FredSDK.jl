module TestFredMCP
using Test
import HTTP, JSON, TOML, FredSDK
using InteractiveUtils: subtypes
const ROOT = pkgdir(FredSDK)
const D = FredSDK.FredMCP
const MCP_VERSION = "2026-07-28"
function mcp_line(id, method::String, params::Dict{String,Any} = Dict{String,Any}(); version = MCP_VERSION)
    params = copy(params)
    if version !== nothing
        params["_meta"] = Dict{String,Any}("io.modelcontextprotocol/protocolVersion" => version,
            "io.modelcontextprotocol/clientCapabilities" => Dict{String,Any}(),
            "io.modelcontextprotocol/clientInfo" => Dict{String,Any}("name" => "fred-test", "version" => "1.0.0"))
    end
    return JSON.json(Dict{String,Any}("jsonrpc" => "2.0", "id" => id, "method" => method, "params" => params))
end
mcp_call_line(id, name::String, arguments::Dict{String,Any}) =
    mcp_line(id, "tools/call", Dict{String,Any}("name" => name, "arguments" => arguments))
# the text that a host gives its model, for a tools/call result -
result_text(response) = response["result"]["content"][1]["text"]
@testset "FRED MCP server" begin
    demo_key = "abcdefghijklmnopqrstuvwxyz123456" # the example key of the FRED documentation, not a registered key
    fixtures = joinpath(pkgdir(D.FredSDK), "test", "fixtures")
    fixture_path(path) = joinpath(fixtures, replace(lstrip(path, '/'), "/" => "_") * ".json")

    # each tool, the endpoint path that it calls, and arguments that hold its required arguments -
    series = Dict{String,Any}("series_id" => "GNPCA")
    expected = [
        ("get_series", "/fred/series", series),
        ("get_series_categories", "/fred/series/categories", series),
        ("get_series_observations", "/fred/series/observations", series),
        ("get_series_release", "/fred/series/release", series),
        ("search_series", "/fred/series/search", Dict{String,Any}("search_text" => "natural gas")),
        ("search_series_tags", "/fred/series/search/tags", Dict{String,Any}("series_search_text" => "natural gas")),
        ("search_series_related_tags", "/fred/series/search/related_tags",
            Dict{String,Any}("series_search_text" => "natural gas", "tag_names" => "monthly;usa")),
        ("get_series_tags", "/fred/series/tags", series),
        ("get_series_updates", "/fred/series/updates", Dict{String,Any}()),
        ("get_series_vintage_dates", "/fred/series/vintagedates", series),
        ("get_category", "/fred/category", Dict{String,Any}()),
        ("get_category_children", "/fred/category/children", Dict{String,Any}("category_id" => 13)),
        ("get_category_related", "/fred/category/related", Dict{String,Any}("category_id" => 32073)),
        ("get_category_series", "/fred/category/series", Dict{String,Any}("category_id" => 125)),
        ("get_category_tags", "/fred/category/tags", Dict{String,Any}("category_id" => 125)),
        ("get_category_related_tags", "/fred/category/related_tags", Dict{String,Any}("category_id" => 125, "tag_names" => "services;quarterly")),
        ("get_releases", "/fred/releases", Dict{String,Any}()),
        ("get_releases_dates", "/fred/releases/dates", Dict{String,Any}("include_release_dates_with_no_data" => true)),
        ("get_release", "/fred/release", Dict{String,Any}("release_id" => 53)),
        ("get_release_dates", "/fred/release/dates", Dict{String,Any}("release_id" => 82)),
        ("get_release_series", "/fred/release/series", Dict{String,Any}("release_id" => 51)),
        ("get_release_sources", "/fred/release/sources", Dict{String,Any}("release_id" => 51)),
        ("get_release_tags", "/fred/release/tags", Dict{String,Any}("release_id" => 86)),
        ("get_release_related_tags", "/fred/release/related_tags", Dict{String,Any}("release_id" => 86, "tag_names" => "sa;foreign")),
        ("get_release_tables", "/fred/release/tables", Dict{String,Any}("release_id" => 53)),
        ("get_sources", "/fred/sources", Dict{String,Any}()),
        ("get_source", "/fred/source", Dict{String,Any}("source_id" => 1)),
        ("get_source_releases", "/fred/source/releases", Dict{String,Any}("source_id" => 1)),
        ("get_tags", "/fred/tags", Dict{String,Any}()),
        ("get_related_tags", "/fred/related_tags", Dict{String,Any}("tag_names" => "monetary aggregates;weekly")),
        ("get_tags_series", "/fred/tags/series", Dict{String,Any}("tag_names" => "slovenia;food")),
        ("get_maps_shapes", "/geofred/shapes/file", Dict{String,Any}("shape" => "state")),
        ("get_maps_series_group", "/geofred/series/group", Dict{String,Any}("series_id" => "SMU56000000500000001a")),
        ("get_maps_series_data", "/geofred/series/data", Dict{String,Any}("series_id" => "WIPCPI")),
        ("get_maps_regional_data", "/geofred/regional/data", Dict{String,Any}("series_group" => "882", "region_type" => "state",
            "date" => "2013-01-01", "season" => "NSA", "units" => "Dollars")),
        ("get_release_observations", "/fred/v2/release/observations", Dict{String,Any}("release_id" => 52, "limit" => 2)),
    ]

    @testset "one tool for each FredSDK endpoint" begin
        @test length(expected) == 36 && length(unique(first.(expected))) == 36
        paths = [entry[2] for entry in expected]
        @test length(unique(paths)) == 36
        # the FredSDK fixtures hold one response for each endpoint path of the package -
        @test Set(fixture_path(path) for path in paths) == Set(joinpath(fixtures, file) for file in readdir(fixtures))
        # The network tests add an external mock subtype. Count only models owned by the SDK.
        @test count(T -> parentmodule(T) === FredSDK, subtypes(FredSDK.AbstractFredEndpointModel)) == 36

        server = D.build_fred_server(Dict{String,Any}("baseurl" => "http://127.0.0.1:9", "apikey" => demo_key))
        @test sort(collect(keys(server.tools))) == sort(first.(expected))
        for (name, tool) in server.tools
            schema = tool.inputschema
            @test schema["type"] == "object" && schema["additionalProperties"] == false
            @test !haskey(schema["properties"], "apikey") # a call never sets the key
            @test issubset(schema["required"], keys(schema["properties"]))
            @test !isempty(tool.description)
            for (argument, property) in schema["properties"]
                @test property["type"] in ("string", "integer", "boolean") && !isempty(property["description"])
            end
        end
        # the input schema follows the fields of the endpoint model -
        observations = server.tools["get_series_observations"].inputschema
        @test Set(keys(observations["properties"])) ==
            Set(String(f) for f in fieldnames(D.FredSDK.MyFredSeriesObservationsEndpointModel) if f != :apikey)
        @test observations["required"] == ["series_id"]
        @test observations["properties"]["limit"]["type"] == "integer"
        @test server.tools["get_release_tables"].inputschema["properties"]["include_observation_values"]["type"] == "boolean"
        @test server.tools["get_maps_regional_data"].inputschema["required"] == ["series_group", "region_type", "date", "season", "units"]
        @test occursin("search_rank", server.tools["search_series"].inputschema["properties"]["order_by"]["description"])
        @test occursin("series_count", server.tools["get_tags"].inputschema["properties"]["order_by"]["description"])
        @test server.tools["get_maps_regional_data"].inputschema["properties"]["units"]["description"] != observations["properties"]["units"]["description"]
        # tag_names selects the tags that a tags endpoint returns, and the series that a series endpoint returns -
        @test startswith(server.tools["get_tags"].inputschema["properties"]["tag_names"]["description"], "Tag names to return")
        @test startswith(server.tools["get_category_series"].inputschema["properties"]["tag_names"]["description"], "Tag names that every series")
        @test occursin("WIPCPI", server.tools["get_maps_series_data"].inputschema["properties"]["series_id"]["description"])
    end

    @testset "configuration" begin
        mktempdir() do folder
            path = joinpath(folder, "Configuration.toml")
            missing_file = D.load_server_configuration(path)
            @test haskey(missing_file, "setup_error") && !haskey(missing_file, "apikey")
            template = read(joinpath(ROOT, "conf", "Configuration-template.toml"), String)
            write(path, template)
            @test haskey(D.load_server_configuration(path), "setup_error") # the template holds no key
            write(path, replace(template, "paste-your-FRED-API-key-here" => demo_key))
            ready = D.load_server_configuration(path)
            @test ready == Dict("baseurl" => "https://api.stlouisfed.org", "apikey" => demo_key)
            write(path, "[connection]\napikey = \"$(demo_key)\"oops\n")
            broken = D.load_server_configuration(path)
            @test haskey(broken, "setup_error") && !occursin(demo_key, broken["setup_error"])

            # a server with no configuration still answers discover and list, and each tool reports the reason -
            server = D.build_fred_server(missing_file)
            @test D.process_message(server, mcp_line(1, "server/discover"))["result"]["supportedVersions"] == [MCP_VERSION]
            @test length(D.process_message(server, mcp_line(2, "tools/list"))["result"]["tools"]) == 36
            response = D.process_message(server, mcp_call_line(3, "search_series", Dict{String,Any}("search_text" => "gas")))
            @test response["result"]["isError"] == true && occursin("configuration file", result_text(response))
        end
    end

    @testset "every tool against a local FRED" begin
        requests = Dict{String,String}[] # the path, the query without the key, and the key of each request
        long_rows = JSON.json(Dict("observations" => [Dict("date" => "2010-01-01", "value" => "3.00") for i in 1:2000]))
        function local_fred(request)
            uri = HTTP.URI(request.target)
            query = HTTP.queryparams(uri)
            key = get(query, "api_key", "")
            if uri.path == "/fred/v2/release/observations" # version 2 takes the key in the Authorization header
                key = replace(HTTP.header(request, "Authorization"), "Bearer " => "")
            end
            push!(requests, Dict("path" => uri.path, "target" => request.target, "key" => key))
            json_type = ["Content-Type" => "application/json; charset=UTF-8"]
            if key != demo_key
                return HTTP.Response(400, json_type, "{\"error_code\": 400, \"error_message\": \"Bad Request.  The api_key is not registered.\"}")
            end
            series_id = get(query, "series_id", "")
            if series_id == "NOTASERIES"
                return HTTP.Response(400, json_type, "{\"error_code\": 400, \"error_message\": \"Bad Request.  The series does not exist.\"}")
            elseif series_id == "ECHO" # a careless upstream that repeats the request, with its key, in its error message
                return HTTP.Response(400, json_type, JSON.json(Dict("error_code" => 400, "error_message" => "Bad Request for $(request.target)")))
            elseif series_id == "ECHO200" # a successful response that repeats the request, with its key
                return HTTP.Response(200, json_type, JSON.json(Dict("request" => request.target)))
            elseif series_id == "LONG"
                return HTTP.Response(200, json_type, long_rows)
            end
            if isfile(fixture_path(uri.path)) == false
                return HTTP.Response(404, json_type, "{}")
            end
            return HTTP.Response(200, json_type, read(fixture_path(uri.path), String))
        end
        fred = HTTP.serve!(local_fred, "127.0.0.1", 8716; listenany = true, verbose = -1)
        try
            configuration = Dict{String,Any}("baseurl" => "http://127.0.0.1:$(HTTP.port(fred))", "apikey" => demo_key)
            server = D.build_fred_server(configuration)
            ask(line) = D.process_message(server, line)
            answers = String[] # every message that the server writes, to check that none holds the key

            # each tool calls its endpoint, and returns the JSON response of FRED -
            for (index, (name, path, arguments)) in enumerate(expected)
                response = ask(mcp_call_line(index, name, arguments))
                push!(answers, JSON.json(response))
                @test response["result"]["isError"] == false
                @test requests[end]["path"] == path
                if name != "get_maps_shapes"
                    @test response["result"]["structuredContent"] == JSON.parse(read(fixture_path(path), String))
                end
            end
            @test length(requests) == 36

            # the arguments of a call go into the query, encoded for a URL -
            ask(mcp_call_line(40, "search_series", Dict{String,Any}("search_text" => "natural gas&api_key=other", "limit" => 3)))
            query = HTTP.queryparams(HTTP.URI(requests[end]["target"]))
            @test query["search_text"] == "natural gas&api_key=other" && query["limit"] == "3" && query["api_key"] == demo_key
            ask(mcp_call_line(41, "get_releases_dates", Dict{String,Any}("include_release_dates_with_no_data" => true)))
            @test HTTP.queryparams(HTTP.URI(requests[end]["target"]))["include_release_dates_with_no_data"] == "true"

            # the shapes tool keeps the properties of each region, and leaves out the boundaries -
            shapes = ask(mcp_call_line(42, "get_maps_shapes", Dict{String,Any}("shape" => "state")))
            fixture = JSON.parse(read(fixture_path("/geofred/shapes/file"), String))
            @test shapes["result"]["structuredContent"]["regions"] == [feature["properties"] for feature in fixture["features"]]
            @test !occursin("coordinates", result_text(shapes))

            # version 2 sends the key in the Authorization header, not in the URL -
            ask(mcp_call_line(43, "get_release_observations", Dict{String,Any}("release_id" => 52, "limit" => 2)))
            @test requests[end]["key"] == demo_key && !occursin(demo_key, requests[end]["target"])

            # wrong arguments are tool execution errors, and they never reach FRED -
            number_of_requests = length(requests)
            for (name, arguments) in (("get_series", Dict{String,Any}("series_id" => "GNPCA", "apikey" => "x" ^ 32)),
                    ("get_series", Dict{String,Any}("series" => "GNPCA")),
                    ("get_series", Dict{String,Any}("series_id" => 42)),
                    ("get_release", Dict{String,Any}("release_id" => "53")),
                    ("get_release", Dict{String,Any}("release_id" => true)),
                    ("get_release", Dict{String,Any}("release_id" => 53.5)),
                    ("get_release_tables", Dict{String,Any}("release_id" => 53, "include_observation_values" => 1)))
                response = ask(mcp_call_line(50, name, arguments))
                push!(answers, JSON.json(response))
                @test response["result"]["isError"] == true && startswith(result_text(response), "ArgumentError")
            end
            unknown = ask(mcp_call_line(51, "get_series", Dict{String,Any}("series" => "GNPCA")))
            @test occursin("unknown argument: series", result_text(unknown)) && occursin("series_id", result_text(unknown))
            @test length(requests) == number_of_requests

            # errors of FRED are tool execution errors with the message of FRED, and never show the key -
            missing_series = ask(mcp_call_line(52, "get_series", Dict{String,Any}("series_id" => "NOTASERIES")))
            push!(answers, JSON.json(missing_series))
            @test missing_series["result"]["isError"] == true && occursin("The series does not exist", result_text(missing_series))
            echoed = ask(mcp_call_line(53, "get_series", Dict{String,Any}("series_id" => "ECHO")))
            push!(answers, JSON.json(echoed))
            @test echoed["result"]["isError"] == true && occursin("<your API key>", result_text(echoed))
            echoed_success = ask(mcp_call_line(55, "get_series", Dict{String,Any}("series_id" => "ECHO200")))
            push!(answers, JSON.json(echoed_success))
            @test echoed_success["result"]["isError"] == true && occursin("holds the API key", result_text(echoed_success))

            # a result that is too long is a tool execution error that tells the model how to ask for less -
            long = ask(mcp_call_line(54, "get_series_observations", Dict{String,Any}("series_id" => "LONG")))
            push!(answers, JSON.json(long))
            @test long["result"]["isError"] == true && occursin("at most $(D.MAX_RESULT_CHARACTERS)", result_text(long))

            # the key went to FRED with every request, and never into an MCP message -
            @test all(request -> request["key"] == demo_key, requests)
            @test all(answer -> !occursin(demo_key, answer), answers)
        finally
            close(fred)
        end
    end
end

@testset "Reject a different credential destination" begin
    mktemp() do file, io
        write(io, "[connection]\napikey = \"$(repeat("a",32))\"\nbaseurl = \"https://example.org\"\n")
        close(io)
        @test haskey(D.load_server_configuration(file), "setup_error")
    end
end

@testset "Host configuration and stdio" begin
    claude = JSON.parse(read(joinpath(ROOT, ".mcp.json"), String))["mcpServers"]["fred"]
    codex = TOML.parsefile(joinpath(ROOT, ".codex", "config.toml"))["mcp_servers"]["fred"]
    for entry in (claude, codex)
        @test entry["command"] == "julia"
        @test entry["args"] == ["--startup-file=no", "--project=.", "fred-mcp/server.jl"]
    end
    @test codex["default_tools_approval_mode"] == "prompt"
    @test "FRED_CREDENTIALS" in codex["env_vars"]

    # Use Pkg.test's resolved environment even when the source tree has no Manifest.
    script = joinpath(ROOT, "fred-mcp", "server.jl")
    project = dirname(Base.active_project())
    cmd = `$(Base.julia_cmd()) --startup-file=no --project=$project $script`
    messages = [
        """{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18"}}""",
        """{"jsonrpc":"2.0","method":"notifications/initialized"}""",
        """{"jsonrpc":"2.0","id":2,"method":"ping"}""",
        """{"jsonrpc":"2.0","id":3,"method":"server/discover"}""",
        """{"jsonrpc":"2.0","id":4,"method":"tools/list"}""",
        """{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"get_category"}}""",
        "{",
        """{"jsonrpc":"2.0","id":6,"method":"tools/call","params":{"name":"unknown"}}"""
    ]
    mktempdir() do dir
        child = addenv(cmd, "FRED_CREDENTIALS" => joinpath(dir, "missing.toml"))
        input = IOBuffer(join(messages, "\n") * "\n")
        replies = JSON.parse.(readlines(pipeline(child, stdin=input)))
        @test length(replies) == 7
        @test replies[1]["result"]["serverInfo"]["name"] == "fred"
        @test replies[2]["id"] == 2 && haskey(replies[2], "result")
        @test "2026-07-28" in replies[3]["result"]["supportedVersions"]
        @test length(replies[4]["result"]["tools"]) == 36
        @test replies[5]["result"]["isError"] == true
        @test replies[6]["error"]["code"] == -32700
        @test replies[7]["error"]["code"] == -32602
    end
end
end
