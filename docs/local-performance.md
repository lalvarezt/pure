# Personal performance fork

The `experiments` branch contains the local performance changes. Install it with:

```fish
fisher install lalvarezt/pure@experiments
```

Fisher and Topgrade update that branch directly. No local patch needs to be
reapplied. The `master` branch remains an upstream base. New upstream changes
reach `experiments` after an explicit merge and validation.

## Performance decisions

- Noninteractive startup skips prompt defaults and the newline hook. Fisher
  lifecycle handlers explicitly initialize defaults when needed. Uninstall
  restores the default prompt and title and leaves file removal to Fisher.
- Default-setting logic preserves universal settings and global overrides.
- Git rendering reads one porcelain-v2 status snapshot per render. It retains
  dirty state, stashes, numbered indicators, and upstream divergence. Detached
  HEADs display a short commit ID instead of running `git name-rev`.
- Prompt Git calls go through `_pure_git` with the subcommand first. Before
  status reads files, one config query identifies repository and worktree
  filters to disable. Repeat the query on every render because config can
  change in place. Keep optional locks disabled with `GIT_OPTIONAL_LOCKS=0`.
- Git state refreshes on each render. Caching by directory would hide edits,
  commits, and stashes made in the current directory.
- Container detection uses builtins and readable `/proc` files. The normal
  result is cached within the shell and invalidated when `$container` changes.
- Username display uses `$USER`, with a cached `id` fallback when it is empty.
- Directory suffixes use array slices instead of `tail`.

The combined Git renderer honors Pure's color and symbol settings. Custom
redefinitions of the individual Git rendering helpers do not change it.
Existing fish-async-prompt integration remains supported.

## Local checks

Use Node, Fish, and Git on the host:

```sh
node scripts/test-performance.cjs
```

The harness creates isolated homes, configuration directories, and Git fixtures.
To also exercise the installed async plugin and its configuration, run:

```sh
PURE_ASYNC_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d" node scripts/test-performance.cjs
```

Failed checks append diagnostic records to
`$XDG_STATE_HOME/pure-performance/validation-failures.jsonl`, defaulting to
`~/.local/state/pure-performance/validation-failures.jsonl`. The record includes
the failed assertions and preserved fixture directory. Successful runs remove
their own fixtures and keep previous failure records.

## Measurements

Run:

```sh
node scripts/profile-performance.cjs docs/pure-performance-results.json
```

The baseline is `upstream/master`; `PURE_BASELINE` can select another Git ref.
The script compares upstream, the original startup guards, and this fork using
isolated configurations, warm universal defaults, and a temporary repository.
It also writes a standalone HTML chart.

The recorded full-prompt cases render synchronously without the async plugin.
Repeated-render values include amortized startup. These measurements do not
measure terminal readiness or large repository history scans.

### Upstream 4.19.5 integration

The clean task-start fork was `c49186c`, upstream was `4bc1de9`, and their
merge base was `350de0e`. See the [samples and controls](validation/4.19.5.json)
for the source trees, fixtures, commands, and resource profiles.

Median milliseconds on Linux with Fish 4.10.0 and Git 2.98.0, using 21
rotating runs on one CPU. Repeated cases include eight renders per shell.

| Case | Fork | Merged | Upstream |
| --- | ---: | ---: | ---: |
| Noninteractive startup | 4.29 | 4.21 | 7.12 |
| First full prompt, warm defaults | 12.63 | 13.36 | 20.80 |
| Repeated prompt, 256 tracked files | 4.34 | 5.08 | 10.16 |
| Repeated prompt, 16 local filters | 4.44 | 5.69 | 10.96 |
| Repeated prompt outside a repository | 3.68 | 4.45 | 4.77 |
| Repeated prompt, Git disabled | 3.12 | 3.11 | 4.18 |
| Uninstall event including startup | 20.33 | 5.97 | 13.29 |

The config lookup adds one Git process per normal render. Across 31
alternating pairs it added a median 0.75 ms on the clean fixture and
1.28 ms with 16 filters. Keep this check to pick up filter changes before
reading files. The combined renderer still uses one status scan and skips
the standalone helper's extra HEAD check. Eight clean renders used 16 Git
calls versus 8 on the fork and 64 upstream. Cumulative heap allocations
rose from 51.8 to 53.7 MB per launch, with peak RSS around 13.4 MiB and
no observed index lock.

With 4,096 tracked files and the last edited, controlling the index timestamp
separated the normal scan (6.94 to 7.77 ms) from a full content reread
(13.06 to 13.74 ms). Both results include the slower samples.

Local validation passed 12 isolated checks, a thirteenth with the installed
async worker, 69 targeted Fishtape assertions, and syntax checks on 18
changed Fish files. The fork's container tests now use explicit cgroup
fixtures to avoid host and cache assumptions. Other OS and Fish versions,
concurrent workers, and hosted release workflows were outside this run.

## Upstream maintenance

Fetch upstream, advance local `master` to `upstream/master`, and merge `master`
into `experiments`. Resolve changes against the performance decisions above.
Run the local regression checks and syntax checks before pushing `experiments`.
The optional update notice points to the fork, so it cannot switch Fisher back
to an upstream release.
