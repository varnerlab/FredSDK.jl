using Documenter
using FredSDK

DocMeta.setdocmeta!(FredSDK, :DocTestSetup, :(using FredSDK); recursive = true)

const REPOSITORY = "github.com/varnerlab/FredSDK.jl.git"
const HAS_COMMIT = success(pipeline(
    `git rev-parse --verify HEAD`;
    stdout = devnull,
    stderr = devnull,
))

makedocs(;
    modules = [FredSDK],
    sitename = "FredSDK.jl",
    authors = "Jeffrey Varner",
    # A brand-new local checkout has no HEAD until its first commit. Omitting
    # source links in that one case keeps local documentation previews working.
    repo = HAS_COMMIT ? Remotes.GitHub("varnerlab", "FredSDK.jl") : "",
    remotes = HAS_COMMIT ? Dict() : nothing,
    format = Documenter.HTML(;
        prettyurls = get(ENV, "CI", "false") == "true",
        canonical = "https://varnerlab.github.io/FredSDK.jl",
        edit_link = "main",
        repolink = "https://github.com/varnerlab/FredSDK.jl",
    ),
    pages = [
        "Home" => "index.md",
        "Getting started" => "getting_started.md",
        "MCP server" => "mcp.md",
        "Endpoints" => [
            "Categories" => "categories.md",
            "Releases" => "releases.md",
            "Series" => "series.md",
            "Sources" => "sources.md",
            "Tags" => "tags.md",
            "Maps" => "maps.md",
            "Version 2" => "version2.md",
        ],
        "Handlers" => "handlers.md",
        "Paging" => "paging.md",
        "API reference" => "reference.md",
    ],
    checkdocs = :exports,
)

deploydocs(repo = REPOSITORY, devbranch = "main")
