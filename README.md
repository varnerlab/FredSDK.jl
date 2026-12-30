# FredSDK.jl

FredSDK is a Julia package that calls the 36 endpoints of the FRED (Federal Reserve Economic Data) API and turns each response into a dictionary or a `DataFrame`.

This product uses the FRED® API but is not endorsed or certified by the Federal Reserve Bank of St. Louis. By using FredSDK, you agree to the [FRED® API Terms of Use](https://fred.stlouisfed.org/docs/api/terms_of_use.html).

[FredData.jl](https://github.com/micahjsmith/FredData.jl) and [FredApi.jl](https://github.com/markushhh/FredApi.jl) also let you retrieve FRED series. Choose FredSDK if you want to use the same endpoint model approach for series, regional maps and observations across an entire release.

## Installation

In a Julia 1.10 or later project, run

```julia
using Pkg
Pkg.add(url = "https://github.com/varnerlab/FredSDK.jl.git")
```

If you previously installed this project as `FredAPI`, remove that dependency from your environment before adding `FredSDK`. Update `using FredAPI` to `using FredSDK` and change any `FredAPI.` prefixes to `FredSDK.`. To keep the old import while migrating, pin the [pre-rename revision](https://github.com/varnerlab/FredSDK.jl/tree/1ee776e2b2c3ce53b1205c8e2ddce7bb27ab8fc8) with `rev = "1ee776e2b2c3ce53b1205c8e2ddce7bb27ab8fc8"` in the URL-based install command.

## Configuration

You need a FRED API key, which you request on the [API key page of FRED](https://fred.stlouisfed.org/docs/api/api_key.html). Create the file `conf/Configuration.toml` in your project folder with these lines, paste your key between the quotes on the `apikey` line, and add the file to your `.gitignore` file, so that git does not track your key:

```toml
[connection]
apikey = "paste-your-FRED-API-key-here"
baseurl = "https://api.stlouisfed.org"
```

## Example

We'll search for a series, then fetch the observations of the first series that the search returns, and show its first three observations:

```julia
using FredSDK
connection = read_configuration("conf/Configuration.toml");
search = MyFredSeriesSearchEndpointModel(apikey = connection["apikey"], search_text = "real gross domestic product", limit = 1);
found = api(MyFredSeriesSearchEndpointModel, url(connection["baseurl"], search); handler = process_search_response_dataframe);
model = MyFredSeriesObservationsEndpointModel(apikey = connection["apikey"], series_id = found[1, :id]);
request_url = url(connection["baseurl"], model);
observations = api(MyFredSeriesObservationsEndpointModel, request_url; handler = process_observations_response_dataframe);
first(observations, 3)
```

## AI assistants

FredSDK includes a read-only Model Context Protocol (MCP) server with 36 tools for FRED data. Ask a connected assistant to find the unemployment rate series and retrieve its last 12 observations.

See the [MCP setup guide](fred-mcp/README.md) for Claude Code, Codex and other stdio hosts.

## Using multiple SDKs

The Varnerlab SDKs deliberately use the same names for common operations. Each module defines its own `url` and `api` functions. When you use several SDKs together, `import` the modules and qualify each call so Julia knows which function to use.

This example builds two request URLs without sending either request. The FRED key is a placeholder. Keep URLs containing a real key private.

```julia
import AlpacaSDK, FredSDK

clock = AlpacaSDK.MyClockEndpointModel()
AlpacaSDK.url("https://paper-api.alpaca.markets/v2", clock)

series = FredSDK.MyFredSeriesEndpointModel(apikey = "example", series_id = "GDP")
FredSDK.url("https://api.stlouisfed.org", series)
```

## Documentation and license

The documentation is at [https://varnerlab.github.io/FredSDK.jl](https://varnerlab.github.io/FredSDK.jl). FredSDK is released under the MIT license, in `LICENSE`.

## Citation

Please cite the version of FredSDK.jl you used. GitHub's **Cite this repository** menu provides a citation based on [CITATION.cff](CITATION.cff).

## Development

We used Claude to help implement the API client, write tests and draft documentation. A human maintainer reviewed the generated code. We used OpenAI Codex to help prepare the package for Julia's General registry and check the installation and tests.
