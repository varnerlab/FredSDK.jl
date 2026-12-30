# FRED MCP server

FredSDK v0.1.1 adds a read-only Model Context Protocol (MCP) server with 36 tools, one for each FRED endpoint. It uses the same Julia models as the SDK. It can list tools without a key.

## Connect from a checkout

1. Run `julia --startup-file=no --project=. -e 'using Pkg; Pkg.instantiate()'` in the repository root.
2. Copy [the template](../conf/Configuration-template.toml) to `conf/Configuration.toml` and enter your [FRED API key](https://fred.stlouisfed.org/docs/api/api_key.html). Keep the base URL set to `https://api.stlouisfed.org`. To use a file elsewhere, set `FRED_CREDENTIALS` to its absolute path. Keep the file out of Git.
3. Start Claude Code or Codex in the repository root. Review the local server configuration in [the Claude configuration](../.mcp.json) or [the Codex configuration](../.codex/config.toml). Enable `fred` and check the tools with `/mcp`. Restart the server after changing credentials.

## Connect from a Julia project

If your project already contains FredSDK v0.1.1 or later, configure a stdio host to run the following command. Replace the project path and pass `FRED_CREDENTIALS` to the process. No course repository or separate server installation is needed.

```sh
julia --startup-file=no --project=/absolute/path/to/project -e 'import FredSDK; FredSDK.serve_mcp()'
```

## Try a query

> Find the monthly U.S. unemployment rate, confirm the series ID and units, then return the 12 most recent observations in chronological order.

The host can use `search_series`, `get_series` and `get_series_observations`. Other tools cover categories, releases, sources, tags and regional maps. To inspect the exact input fields, request `tools/list`. If a result exceeds 40,000 characters, restrict the date range or lower the limit.

The server reads one JSON-RPC message per line from stdin and writes only responses to stdout. If discovery succeeds but a data request fails, check the credentials path in the host environment. Do not paste your key into chat.

This product uses the FRED® API but is not endorsed or certified by the Federal Reserve Bank of St. Louis. [FRED API terms](https://fred.stlouisfed.org/docs/api/terms_of_use.html).
