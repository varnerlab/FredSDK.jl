# MCP server

FredSDK includes a read-only Model Context Protocol (MCP) server with 36 tools for FRED data. Ask a connected assistant to find the unemployment rate series and retrieve its last 12 observations.

## Run from the installed package

Use FredSDK version 0.1.1 or later. Follow [Getting started](getting_started.md) to prepare the credentials in `conf/Configuration.toml`. Set `FRED_CREDENTIALS` to its absolute path in the host environment. Keep keys out of prompts and version control.

Configure your MCP host to start Julia with these arguments. Replace the absolute project path with your own.

```sh
julia --startup-file=no --project=/absolute/path/to/project -e 'import FredSDK; FredSDK.serve_mcp()'
```

The process waits for JSON-RPC on standard input. It can answer `tools/list` before credentials are available. Restart the process after changing the configuration file.

For a checkout, see the [server setup and examples](https://github.com/varnerlab/FredSDK.jl/tree/main/fred-mcp). The repository includes configuration files for Claude Code and Codex.

```@docs
FredSDK.serve_mcp
```
