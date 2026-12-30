module FredMCP

    # load external packages -
    import ..FredSDK # the FRED SDK: one endpoint model for each endpoint, url(...) for the request URLs, and api(...) for the calls
    import JSON # write JSON text: the MCP messages, and the length check of a result

    # Load the server code. The FRED calls go through the FredSDK package -
    include("Types.jl")   # the MCP tool, server, and client models
    include("Factory.jl") # build(...) for tools and servers
    include("Utility.jl") # read the configuration file that holds the API key
    include("Tools.jl")   # how a FRED tool works: the arguments, the input schema, and the call to FRED
    include("Catalog.jl") # the 36 tools of the FRED server, one for each endpoint of the FRED API
    include("Server.jl")  # the MCP server: process one message, and the server loop
    include("Client.jl")  # the MCP client: start a server, and send it requests
end
