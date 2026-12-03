<!-- markdownlint-disable MD033 MD013 MD041 -->
<p align="center">
  <picture>
    <source
      media="(prefers-color-scheme: dark)"
      srcset="docs/src/assets/social/readme-dark-static.png">
    <img
      src="docs/src/assets/social/readme-static.png"
      width="640"
      alt="DistSSHKit. A toolkit for running Julia computations across multiple machines over SSH.">
  </picture>
</p>
<!-- markdownlint-enable MD033 MD013 MD041 -->

[English](README.md) | [简体中文](README.zh.md) | [日本語](README.ja.md)

<!-- markdownlint-disable MD013 -->
[![CI (main, dev)](https://img.shields.io/github/actions/workflow/status/yamanori99/DistSSHKit.jl/CI.yml?branch=main&style=flat-square&logo=githubactions&logoColor=white&label=CI%20(main%2C%20dev))](https://github.com/yamanori99/DistSSHKit.jl/actions/workflows/CI.yml)
[![General](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fjuliahub.com%2Fdocs%2FGeneral%2FDistSSHKit%2Fstable%2Fpkg.json&query=%24.version&label=General&style=flat-square&color=9558B2)](https://juliahub.com/ui/Packages/General/DistSSHKit)
[![Codecov](https://img.shields.io/codecov/c/github/yamanori99/DistSSHKit.jl?style=flat-square&logo=codecov&logoColor=white)](https://codecov.io/gh/yamanori99/DistSSHKit.jl)
[![docs-stable](https://img.shields.io/badge/docs-stable-blue?style=flat-square&logo=gitbook&logoColor=white)](https://yamanori99.github.io/DistSSHKit.jl/stable/)
[![docs-dev](https://img.shields.io/badge/docs-dev-blue?style=flat-square&logo=gitbook&logoColor=white)](https://yamanori99.github.io/DistSSHKit.jl/dev/)
[![Julia 1.13+](https://img.shields.io/badge/Julia-1.13+-9558B2?style=flat-square&logo=julia&logoColor=white)](https://yamanori99.github.io/DistSSHKit.jl/stable/requirements/)
[![code style: runic](https://img.shields.io/badge/code_style-%E1%9A%B1%E1%9A%A2%E1%9A%BE%E1%9B%81%E1%9A%B2-black)](https://github.com/fredrikekre/Runic.jl)
[![License](https://img.shields.io/badge/License-MIT-yellow?style=flat-square)](LICENSE)
[![Discussions](https://img.shields.io/badge/GitHub-Discussions-blueviolet?style=flat-square&logo=github)](https://github.com/yamanori99/DistSSHKit.jl/discussions)
<!-- markdownlint-enable MD013 -->

## DistSSHKit

DistSSHKit is a toolkit for running Julia computations across multiple
machines over SSH. A pair of workstations and a larger set of lab machines
work the same way.
Supported platforms are **macOS, Linux, and WSL2 Ubuntu** (native Windows
is not supported).

Install it with `pkg> add DistSSHKit` and use it through one command,
`julia -m DistSSHKit`.
[DistSSHRun](https://github.com/yamanori99/DistSSHRun.jl) and
[DistSSHQueue](https://github.com/yamanori99/DistSSHQueue.jl) come with it,
and you reach both through that command.

A job runs in one of two places.

- **This machine.** Start it here. The SSH connection stays open until
  it finishes. The commands are `go`, `ride`, `drive`,
  `hostinfo`, `pool`, `demo`, and `progress`.
- **Queue host.** An always-on machine. Leave the job there. Jobs run
  one at a time. Install the same package there. A dropped laptop does
  not stop a job already left there. The commands are `submit`, `status`,
  `watch`, `cancel`, `fetch`, and `serve`. `qhost` names that machine.

**Prepare hosts** is shared. `setup` prepares SSH hosts. `up` puts the
same Julia channel on each machine. Do that before either place.

## Install

From the Julia REPL, press `]` to enter Pkg mode and run:

```julia
pkg> add DistSSHKit
```

Or, equivalently, use the `Pkg` API:

```julia
julia> import Pkg; Pkg.add("DistSSHKit")
```

The machine you start from also needs **`ssh`** and **`rsync`**, as well as
**`git`** if you use git deployment. `pkg> add` does not install these. For the
full list of requirements, see
[Requirements](https://yamanori99.github.io/DistSSHKit.jl/stable/requirements/).

For everything else, see the
**[Documentation](https://yamanori99.github.io/DistSSHKit.jl/stable/)**.

## Usage

### Basic terms

- **Host** — a machine that does the computation: this machine (head) or an
  SSH destination (`user@hostname`, a Host alias).
- **Process** — a single running `julia` instance. Each process has its own
  memory and runs independently at the OS level.
  (A run launches multiple `julia` processes to run
  work in parallel, even on a single machine. It is built on Distributed.jl.)
- **Master** — the process on the machine the run starts from. With `go`,
  it plans the slots; with `drive`, it hands work to the workers and
  collects the results. That machine is this machine when you run `go` /
  `drive` here, and the queue host when the job was left there.
- **Worker** — a process that receives work from the master and runs it.

For example, if you run `go` or `drive` on your own machine, that machine is the
one the job started from. Each machine can run several workers
(this machine may run none),
and you can add as many remote machines as you like.

<!-- markdownlint-disable MD033 MD013 -->
<p align="center">
  <picture>
    <source
      media="(prefers-color-scheme: dark)"
      srcset="docs/src/assets/diagram/topology-dark.svg">
    <source
      media="(prefers-color-scheme: light)"
      srcset="docs/src/assets/diagram/topology.svg">
    <img
      alt="Drive topology: master and workers"
      src="docs/src/assets/diagram/topology.png">
  </picture>
</p>
<!-- markdownlint-enable MD033 MD013 -->

The diagram shows **drive**: one master on this machine and workers on each
host. **go** uses the same machine tokens, but there is no master/worker
relationship; each host runs the script on its own.

```text
--head-workers 2       # drive / ride: two workers on this machine
--head-slots 2         # go: two slots on this machine
2*user@hostname        # two on that SSH host (quote `*` in the shell)
user@hostname          # bare host = one worker or slot
```

There is no limit on the number of SSH hosts. More hosts do mean more time spent
on SSH connections and deployment, so it is best to start with a few and scale
up from there.

Before you use an SSH host, make sure it meets the following conditions:

- You can log in from the machine the run starts from over SSH without a
  password.
- Julia is installed, with the **same major.minor version** as on that machine
  (`setup --check` verifies this). Match the channel with `up` first.

For details, see
[Requirements](https://yamanori99.github.io/DistSSHKit.jl/stable/requirements/).

### This machine: go, ride, drive

There are three ways to run a script:

- **go** — each host runs your `.jl` file as is, from start to finish.
- **ride** — DistSSHKit splits up independent `map`, filter, comprehension, or
  indexed `for` work (experimental; works on the parent or SSH workers).
- **drive** — one master distributes work to workers (built on Distributed.jl).

### Inspect: hostinfo and pool (hosts)

- **pool** / **pool!** — reports the cores and RAM of the listed hosts. It uses
  SSH, hence the bang. It does not recommend a worker count. Unreachable hosts
  stay in the list with `ok=false`. Missing facts are not zero.
- **hostinfo** — prints identity, RAM, CPU, OS, and Julia. DistSSHRun only;
  Queue does not forward it.

For go, drive, and ride, listed machine tokens use `N*host` (bare host = 1).
Head placement uses `--head-workers` or `--head-slots`. With no remote tokens,
`go` still gets one head slot unless `--head-slots 0`; drive / ride default to
0 head workers until `--head-workers`. `go --repeat` may omit counts on pool
hosts (uncapped). None of these is a dashboard.

`go` alone is already quite useful. A common workflow is to confirm a standalone
run with `go` first, then move on to `ride` or `drive` when you need them.
Use `hostinfo` and `pool` to inspect hosts before you run.

### Ways to call DistSSHKit

- **CLI** — run DistSSHKit from the terminal.
  Example: `julia --project=. -m DistSSHKit go user@host1 script.jl`.
  Command flags: `julia -m DistSSHKit help go`.
  This suits quick experiments and shell scripts.
- **Julia** — call functions from your own Julia code (a script, the REPL, or
  another package): `setup!`, `go!`, `drive!`, `pool!`, and
  the other `!` functions.

CLI flags map one-to-one onto the Julia API. For example, `setup --rsync`
corresponds to `setup!(session, :rsync)`.
After `demo install with_kit` and `demo install without_kit`, see
`distsshkit_demos/with_kit/pipeline_square.jl` and
`distsshkit_demos/without_kit/pipeline_pi.jl` for examples.

Both approaches do the same thing; only the way you call them differs. The CLI
is the easiest place to start.

### Preparing remotes

Normally you run `setup` before a script. It deploys the project and installs
dependencies. Specify only one deploy or init action per invocation. On an empty
or missing remote, `go --rsync` or `drive --rsync` can copy the project and
instantiate it in one step (plain `go` and `drive` still assume the remotes are
already prepared).

- First deployment: use either `--rsync` (send the local tree as is) or
  `--clone` (run `git clone` on a repository), not both.
- Dependencies: `--instantiate` (runs `Pkg.instantiate` on the remote).
- Updating (redeploying): `--sync` (`git push`, then `pull` on each remote),
  `--pull` (`pull` only, no push), or `--rsync` again.
- Other modes:
  - `--check` (verifies SSH, Julia, and dependencies)
  - `--cleanup` (kills leftover worker processes)
  - `--prune` (removes the `.distsshkit` go, drive, setup, and runs leaves; the
    deployed tree is kept)
  - `--delete` (removes the remote project directory; destructive)

`--rsync`, `--clone`, `--sync`, `--pull`, `up`, and `up update` ask for
confirmation before running. Pass `-y` or `--yes` to run those
non-interactively, for example from a script. `--delete` and `--prune`
ask for `delete` or `prune`. `-y` and `DISTSSHKIT_YES` still skip that
prompt and delete. That skip stops in DistSSHKit 0.11 (DistSSHRun 0.2).
Pass `--confirm-path` for the
way that remains. `teardown` without `--confirm-path` prints `Would remove`
and deletes nothing, unless `-y` or `DISTSSHKIT_YES` is set. That skip
stops in DistSSHKit 0.11 (DistSSHQueue 0.10).

For details, see
[setup](https://yamanori99.github.io/DistSSHKit.jl/stable/manual/setup/).

> [!NOTE]
> **Not sure whether to use rsync or git?**
>
> - **`--rsync`** — simply sends your local files as is. The remote does not
>   need git. It suits a first try or a one-off run.
> - **`--clone` then `--sync`** — manages the remote as a git repository. This
>   is better if you update the code continuously, or if you want
>   `drive --require-git` to confirm that the remote commit matches your local
>   one for reproducibility.

A typical first-time setup (rsync route) looks like this:

```bash
# Copy the files over
julia --project=. -m DistSSHKit setup --rsync user@host1 user@host2
# Install dependencies
julia --project=. -m DistSSHKit setup --instantiate user@host1 user@host2
# Sanity check
julia --project=. -m DistSSHKit setup --check user@host1 user@host2
```

Other commands that come in handy:

```bash
# Remove go/drive/setup/runs leaves (keeps the project tree)
julia --project=. -m DistSSHKit setup --prune user@host1 user@host2
# Clean up leftover worker processes
julia --project=. -m DistSSHKit setup --cleanup user@host1 user@host2
# Start over from scratch (asks for delete; -y still deletes until DistSSHKit 0.11)
julia --project=. -m DistSSHKit setup --delete user@host1 user@host2
```

### Examples

After setup, run your scripts as follows.

**CLI, go.** Each slot runs `script.jl` once, from start to finish.
Bare `user@host` is one run on that host; `--head-slots N` is N runs on this
machine. `--repeat N` means N runs in total, spread across the listed
hosts.

```bash
julia --project=. -m DistSSHKit go \
  user@host1 user@host2 path/to/script.jl
julia --project=. -m DistSSHKit go --repeat 100 path/to/script.jl
julia --project=. -m DistSSHKit go --repeat 100 \
  user@host1 user@host2 path/to/script.jl
```

**CLI, drive.** For a git deployment, later updates are done with
`setup --sync`. `rsync` works too.

```bash
julia --project=. -m DistSSHKit drive \
  --head-workers 2 4*user@host1 path/to/driver.jl
```

**Julia, go.** Keep `remote=` consistent with `setup!` (omit both to use the
default path).

```julia
using DistSSHKit

remote = "/path/to/project"
session = DistSSHSession(workers=["user@host1"], remote=remote, yes=true)
setup!(session, :rsync, :instantiate)
go!("path/to/script.jl", "user@host1"; remote=remote)
```

**Julia, drive.**

```julia
using DistSSHKit

remote = "/path/to/project"
session = DistSSHSession(workers=["user@host1"], remote=remote, yes=true)
setup!(session, :clone; repo="https://github.com/org/proj.git")
setup!(session, :instantiate)
drive!("path/to/driver.jl", "4*user@host1"; head_workers=2, remote=remote)
setup!(session, :sync)  # later updates
```

`pipeline!` is an optional convenience that chains sync, `drive!`, and collect
in one call. It does not run `setup!`, and its `sync=:rsync` only copies files
without instantiating. Prepare the remotes beforehand, or use
`drive!(…; sync=:rsync)`.
For details, see [API](https://yamanori99.github.io/DistSSHKit.jl/stable/api/).

### Try a demo

The bundled demos let you try DistSSHKit before writing a script of your own.
`with_kit` demonstrates drive; `without_kit` demonstrates standalone runs
and go.

Run them from a **job** project (one where you have run
`pkg> add DistSSHKit`), not from the DistSSHKit checkout:

```bash
julia --project=. -m DistSSHKit demo install with_kit
julia --project=. -m DistSSHKit demo install without_kit
```

```bash
julia --project=. -m DistSSHKit drive --head-workers 2 distsshkit_demos/with_kit/square_file.jl
julia --project=. -m DistSSHKit go --head-slots 2 distsshkit_demos/without_kit/pi_file.jl
```

For a walkthrough, see
[Demo](https://yamanori99.github.io/DistSSHKit.jl/stable/tutorial/demo/).

### Queue host

```text
  client (dev machine, no cap)            queue host (always on, log in here)
  ----------------------------            ------------------------------------
  yours / a colleague's                   FIFO     one job at a time
       |                                  table    ~/.distsshqueue
       |  julia --project=.               julia -m DistSSHKit
       |    -m DistSSHKit                  qhost setup / add-host
       |    qhost:HOST submit              qhost serve
       |    status | fetch | cancel        qhost enable  after reboot
       +--------------------------------> then go / ride / drive
                                          -> workers (parent / child:)
```

**Queue host.** Log in to the macOS or Linux machine that stays on and install the
same package there with `pkg> add DistSSHKit`. Every command you run on the
queue host starts with the word `qhost`, and a `qhost:HOST` token is rejected. The
default Julia environment is enough, so do not pass `--project=.`:

```bash
julia -m DistSSHKit qhost setup
julia -m DistSSHKit qhost add-host parent child:host1
julia -m DistSSHKit qhost serve
```

`qhost enable` makes `serve` start again after a reboot.

**Client.** Stay on the machine that holds the job. `qhost:HOST` is the SSH name
of the queue host, and you put it on `submit`, `status`, `fetch`, and `cancel`.
That connection uses `~/.distsshqueue/env` on the queue host. To learn how to
create that environment, see [Prepare][q-prepare].

```bash
julia --project=. -m DistSSHKit qhost:HOST submit go --head-slots 1 distsshkit_demos/without_kit/pi_echo.jl
```

For details, see [Prepare][q-prepare], [Walkthrough][q-walk], and
[How it runs][q-manual].

## Documentation

- [Home][home]
- First Steps
  - [Requirements][req]
  - This machine
    - [Prepare][t-prepare]
    - [Demo][t-demo]
  - Always-on machine
    - [Prepare the machine][q-prepare]
    - [First job][q-client]
    - [Walkthrough][q-walk]
- User Guide
  - [Overview][manual]
  - Prepare hosts
    - [setup][m-setup]
    - [up][m-up]
  - This machine
    - [go][m-go]
    - [ride][m-ride]
    - [drive][m-drive]
    - [hostinfo][m-hostinfo]
    - [pool][m-pool]
    - [paths][m-paths]
    - [demo][m-demo]
  - Always-on machine
    - [How it runs][q-manual]
    - [Artifacts and paths][q-artifacts]
    - [submit][q-submit]
    - [status][q-status]
    - [fetch][q-fetch]
    - [hosts][q-hosts]
    - [serve][q-serve]
    - [qhost setup][q-setup]
- [API][api]
- News: [NEWS.md](NEWS.md). Through 0.9.0: [HISTORY.md](HISTORY.md).

## Packages

- [DistSSHKit][home] `ceec0504-c968-4be5-b215-667cae0e8f81`
- [DistSSHRun][run] `b568025c-2759-4ef1-8b14-17d00e2cd000`
- [DistSSHQueue][queue] `24254401-70d8-4a51-8ea4-cfab19f5bc73`

## Contributing

Report bugs and request features in
[Issues](https://github.com/yamanori99/DistSSHKit.jl/issues).
Ask questions and share ideas in
[Discussions](https://github.com/yamanori99/DistSSHKit.jl/discussions).
See [CONTRIBUTING.md](CONTRIBUTING.md) for how to contribute.

## Presentations

<!-- markdownlint-disable MD033 -->
<p align="center">
  <a href="docs/src/assets/juliacon2026/distsshkit-juliacon-local-tokyo-2026-poster.pdf">
    <img
      src="docs/src/assets/juliacon2026/distsshkit-juliacon-local-tokyo-2026-poster.png"
      width="400"
      alt="JuliaCon Local Tokyo 2026 poster">
  </a>
</p>
<!-- markdownlint-enable MD033 -->

[JuliaCon Local Tokyo 2026 poster (PDF)](docs/src/assets/juliacon2026/distsshkit-juliacon-local-tokyo-2026-poster.pdf)

## License

The source code is released under the [MIT](LICENSE) license.

<!-- markdownlint-disable MD013 -->
[home]: https://yamanori99.github.io/DistSSHKit.jl/stable/
[req]: https://yamanori99.github.io/DistSSHKit.jl/stable/requirements/
[t-prepare]: https://yamanori99.github.io/DistSSHKit.jl/stable/tutorial/prepare/
[t-demo]: https://yamanori99.github.io/DistSSHKit.jl/stable/tutorial/demo/
[q-prepare]: https://yamanori99.github.io/DistSSHKit.jl/stable/tutorial/queue-prepare/
[q-client]: https://yamanori99.github.io/DistSSHKit.jl/stable/tutorial/queue-client/
[q-walk]: https://yamanori99.github.io/DistSSHKit.jl/stable/tutorial/queue-walkthrough/
[manual]: https://yamanori99.github.io/DistSSHKit.jl/stable/manual/
[m-setup]: https://yamanori99.github.io/DistSSHKit.jl/stable/manual/setup/
[m-up]: https://yamanori99.github.io/DistSSHKit.jl/stable/manual/up/
[m-go]: https://yamanori99.github.io/DistSSHKit.jl/stable/manual/go/
[m-ride]: https://yamanori99.github.io/DistSSHKit.jl/stable/manual/ride/
[m-drive]: https://yamanori99.github.io/DistSSHKit.jl/stable/manual/drive/
[m-hostinfo]: https://yamanori99.github.io/DistSSHKit.jl/stable/manual/hostinfo/
[m-pool]: https://yamanori99.github.io/DistSSHKit.jl/stable/manual/pool/
[m-paths]: https://yamanori99.github.io/DistSSHKit.jl/stable/manual/paths/
[m-demo]: https://yamanori99.github.io/DistSSHKit.jl/stable/manual/demo/
[q-manual]: https://yamanori99.github.io/DistSSHKit.jl/stable/queue/
[q-artifacts]: https://yamanori99.github.io/DistSSHKit.jl/stable/queue/artifacts/
[q-submit]: https://yamanori99.github.io/DistSSHKit.jl/stable/queue/submit/
[q-status]: https://yamanori99.github.io/DistSSHKit.jl/stable/queue/status/
[q-fetch]: https://yamanori99.github.io/DistSSHKit.jl/stable/queue/fetch/
[q-hosts]: https://yamanori99.github.io/DistSSHKit.jl/stable/queue/hosts/
[q-serve]: https://yamanori99.github.io/DistSSHKit.jl/stable/queue/serve/
[q-setup]: https://yamanori99.github.io/DistSSHKit.jl/stable/queue/setup/
[api]: https://yamanori99.github.io/DistSSHKit.jl/stable/api/
[run]: https://yamanori99.github.io/DistSSHRun.jl/stable/
[queue]: https://yamanori99.github.io/DistSSHQueue.jl/stable/
<!-- markdownlint-enable MD013 -->
