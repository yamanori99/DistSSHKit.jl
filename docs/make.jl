using Documenter
using DocumenterLandingPage
using DistSSHKit
using DistSSHQueue
using DistSSHRun
using Base64
using Pkg

include(joinpath(@__DIR__, "pkgeval-badge.jl"))

DocMeta.setdocmeta!(DistSSHKit, :DocTestSetup, :(using DistSSHKit); recursive = true)

refresh_pkgeval_badge("DistSSHKit", joinpath(@__DIR__, "src", "assets", "pkgeval.svg"))

const FAVICON_PNG_B64 = base64encode(read(joinpath(@__DIR__, "src", "assets", "favicon.png")))
const FAVICON_DARK_PNG_B64 = base64encode(read(joinpath(@__DIR__, "src", "assets", "favicon-dark.png")))

function _dep_git_rev(name::AbstractString)::String
    for dep in values(Pkg.dependencies())
        dep.name == name || continue
        rev = dep.git_revision
        rev === nothing && break
        return rev
    end
    return "main"
end

function _pkg_root(mod::Module)::String
    src = pathof(mod)
    src === nothing && error("$(nameof(mod)) has no source path")
    return dirname(dirname(src))
end

# Documenter 1.19 checks every module in `modules`. `checkdocs_ignored_modules`
# only skips submodules found while walking, so it does not drop DistSSHRun or
# DistSSHQueue when they are also in `modules`. They stay there: `@docs` keeps
# a docstring only when its defining module is in that list. This method drops
# them, and their submodules, from the missing-docs set. DistSSHRun 0.1.7 puts
# docstrings on `DistSSHBase` and `DistSSHUp`, and the walk includes those
# modules even after the parent is dropped. Documenter 1.19's untyped
# `allbindings` walks each module and does not call this `Set{Module}` method,
# so the Vector call below is not recursive. `docs/Project.toml` allows 1.19.x
# only (`~1.19`). When upgrading Documenter, check whether this override is
# still required. If `checkdocs_ignored_modules` ignores a top-level module
# listed in `modules`, delete it.
function Documenter.allbindings(checkdocs::Symbol, mods::Set{Module})
    skip = Set{Module}([DistSSHRun, DistSSHQueue])
    under_skip(m::Module) =
        m in skip || (parentmodule(m) !== m && under_skip(parentmodule(m)))
    kept = Module[m for m in mods if !under_skip(m)]
    return Documenter.allbindings(checkdocs, kept)
end

# Run docstrings still `@ref` `host_tokens` and `cache_relpath`. Kit no longer
# defines its own copies. These two stay until a docs build shows the `@ref`s
# resolve. `ride!` and `drive!` still `@ref` `plan`. The manual page is gone,
# so that link would not resolve until Run drops it.
const _DOC_REF_REWRITES = (
    "[`host_tokens`](@ref)" => "`host_tokens`",
    "[`cache_relpath`](@ref)" => "`cache_relpath`",
    "[`plan`](@ref)" => "`plan`",
    "[`collect_host_facts`](@ref)" => "`collect_host_facts`",
)

function _retarget_doc_refs!(mod::Module)
    for (_, multidoc) in Docs.meta(mod)
        multidoc isa Docs.MultiDoc || continue
        for docstr in values(multidoc.docs)
            text = docstr.text
            newtext = Any[part isa String ? replace(part, _DOC_REF_REWRITES...) : part for part in text]
            newtext == collect(Any, text) && continue
            docstr.text = Core.svec(newtext...)
        end
    end
    return nothing
end

_retarget_doc_refs!(DistSSHRun)

makedocs(;
    plugins = [LandingPage()],
    modules = [DistSSHKit, DistSSHRun, DistSSHQueue],
    remotes = Dict(
        _pkg_root(DistSSHRun) => (
            Remotes.GitHub("yamanori99", "DistSSHRun.jl"), _dep_git_rev("DistSSHRun"),
        ),
        _pkg_root(DistSSHQueue) => (
            Remotes.GitHub("yamanori99", "DistSSHQueue.jl"), _dep_git_rev("DistSSHQueue"),
        ),
    ),
    authors = "Takanori Yamamoto, Honoka Ampuku, and contributors",
    sitename = "DistSSHKit.jl",
    format = Documenter.HTML(;
        prettyurls = get(ENV, "CI", nothing) == "true",
        # Pages are served under /stable/. The site root only refreshes there.
        # Canonical must be that stable base, or search results open the refresh page.
        canonical = "https://yamanori99.github.io/DistSSHKit.jl/stable",
        edit_link = "main",
        # api.md is a large autogen page (Documenter default hard limit is 200 KiB).
        size_threshold_ignore = ["api.md"],
        assets = [
            "assets/custom.css",
            # Tab icon follows Documenter theme (`html.theme--*`), not OS scheme.
            RawHTMLHeadContent(
                """<link id="docs-favicon" rel="icon" type="image/png" sizes="32x32" href="data:image/png;base64,$(FAVICON_PNG_B64)" data-light="data:image/png;base64,$(FAVICON_PNG_B64)" data-dark="data:image/png;base64,$(FAVICON_DARK_PNG_B64)"/>""",
            ),
            "assets/favicon-theme.js",
            # Search Console (URL-prefix: https://yamanori99.github.io/DistSSHKit.jl/).
            RawHTMLHeadContent(
                """<meta name="google-site-verification" content="frfWUqaHuYYDmZzSSnBhfguS0Y5YC6zssij5qAot6ww" />""",
            ),
        ],
    ),
    pages = [
        "Home" => "index.md",
        "First Steps" => [
            "Requirements" => "requirements.md",
            "This machine" => [
                "Prepare" => "tutorial/prepare.md",
                "Demo" => "tutorial/demo.md",
            ],
            "Always-on machine" => [
                "Prepare the machine" => "tutorial/queue-prepare.md",
                "First job" => "tutorial/queue-client.md",
                "Walkthrough" => "tutorial/queue-walkthrough.md",
            ],
        ],
        "User Guide" => [
            "Overview" => "manual/index.md",
            "Prepare hosts" => [
                "setup" => "manual/setup.md",
                "up" => "manual/up.md",
            ],
            "This machine" => [
                "go" => "manual/go.md",
                "ride" => "manual/ride.md",
                "drive" => "manual/drive.md",
                "hostinfo" => "manual/hostinfo.md",
                "pool" => "manual/pool.md",
                "paths" => "manual/paths.md",
                "demo" => "manual/demo.md",
            ],
            "Always-on machine" => [
                "How it runs" => "queue/index.md",
                "Artifacts and paths" => "queue/artifacts.md",
                "submit" => "queue/submit.md",
                "status" => "queue/status.md",
                "fetch" => "queue/fetch.md",
                "hosts" => "queue/hosts.md",
                "serve" => "queue/serve.md",
                "qhost setup" => "queue/setup.md",
            ],
        ],
        "Developers" => [
            "Releasing" => "developers/releasing.md",
            "Packages" => "developers/packages.md",
            "Package split" => "developers/package-split.md",
            "Compile bench" => "developers/compile-bench.md",
            "Julia 1.14 impact" => "developers/julia-1.14-impact.md",
        ],
        "API" => "api.md",
        "Talks & posters" => "talks.md",
    ],
    checkdocs = :exports,
)

# Documenter :ico always writes type=image/x-icon first. HTML5 keeps the first type,
# so Firefox treats the SVG/PNG as ICO, drops them, then looks for ./favicon.ico (404)
# and falls back to the sidebar logo.svg.
function rewrite_favicon_types!(build)
    rx_svg = r"""<link href="([^"]*favicon\.svg)" rel="icon" type="image/x-icon" type="image/svg\+xml"/>"""
    rx_png = r"""<link href="([^"]*favicon\.png)" rel="icon" type="image/x-icon" type="image/png" sizes="32x32"/>"""
    n = 0
    for (root, _, files) in walkdir(build)
        for f in files
            endswith(f, ".html") || continue
            path = joinpath(root, f)
            html = read(path, String)
            html2 = replace(
                html,
                rx_svg => s"""<link href="\1" rel="icon" type="image/svg+xml"/>""",
            )
            html2 = replace(
                html2,
                rx_png => s"""<link href="\1" rel="icon" type="image/png" sizes="32x32"/>""",
            )
            if html2 != html
                write(path, html2)
                n += 1
            end
        end
    end
    return println("rewrote favicon type on $n HTML pages")
end

# The sidebar logo and package name are not links. Documenter points both at
# the first page. A click there leaves the page you were reading.
function unlink_sidebar_brand!(build)
    logo = r"""<a (?:class="docs-logo" href="[^"]*"|href="[^"]*" class="docs-logo")>([\s\S]*?)</a>"""
    name = r"""(<div class="docs-package-name"><span class="docs-autofit">)<a href="[^"]*">([^<]*)</a>"""
    n = 0
    for (root, _, files) in walkdir(build)
        for f in files
            endswith(f, ".html") || continue
            path = joinpath(root, f)
            html = read(path, String)
            html2 = replace(html, logo => s"""<div class="docs-logo">\1</div>""")
            html2 = replace(html2, name => s"""\1\2""")
            if html2 != html
                write(path, html2)
                n += 1
            end
        end
    end
    return println("unlinked sidebar brand on $n HTML pages")
end

rewrite_favicon_types!(joinpath(@__DIR__, "build"))
unlink_sidebar_brand!(joinpath(@__DIR__, "build"))

# A pull request from this repository deploys previews/PR<n>.
# A local run has no token, so deploydocs records the criteria and skips.
deploydocs(;
    repo = "github.com/yamanori99/DistSSHKit.jl.git",
    devbranch = "main",
    push_preview = true,
    # stable = latest tagged release; appears after the first v* tag.
    versions = ["stable" => "v^", "v#.#", "dev" => "dev"],
)
