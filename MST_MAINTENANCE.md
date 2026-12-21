# Maintaining the MST integration (fork branch)

This repository is a personal fork of `HKUDS/nanobot`. The Meta-Search Tool
(MST) integration is maintained here on `feat/mst-integration` rather than in
core: upstream prefers MST as an independent integration because the built-in
DDGS search already aggregates multiple engines and SearXNG covers metasearch.
See https://github.com/HKUDS/nanobot/pull/5234 for the scope discussion.

## What the branch carries

| Area | Location |
| --- | --- |
| `mst` search provider | `nanobot/agent/tools/web.py` (`_search_mst`, provider dispatch) |
| Config fields (`mst_engines`, `mst_weights`) | `nanobot/agent/tools/web_config.py` |
| WebUI settings validation (`mstEngines`, `mstWeights`) | `nanobot/webui/settings_capabilities.py` |
| Optional dependency extra | `pyproject.toml` (`[project.optional-dependencies] mst`) |
| User docs | `docs/configuration.md` |
| Tests | `tests/tools/test_search_tools.py`, `tests/webui/test_settings_api.py` |

The extra currently pins `mst-python>=0.6.1` (first release with working macOS
wheels). Bump it here when MST ships a fix users need.

## Install from the fork

```bash
pip install "git+https://github.com/goodtiding5/nanobot@feat/mst-integration#egg=nanobot-ai[mst]"
# or, in an existing install:
pip install 'nanobot-ai[mst]'   # then configure provider "mst"
```

Use `provider: "mst"` in `tools.web.search`, optionally with `mst_engines` /
`mst_weights`. `nanobot plugins enable mst` installs the optional extra on
installations that support it.

## Routine sync

Run `scripts/sync_mst_fork.sh` from a clean tree. It fetches `upstream/main`,
merges it into `feat/mst-integration` (merge commits, matching the branch
history), then runs the MST test suites and `ruff`.

```bash
scripts/sync_mst_fork.sh            # sync + verify, do not push
PUSH=1 scripts/sync_mst_fork.sh     # also push to origin/feat/mst-integration
```

Expect conflicts mainly in these upstream-owned spots when upstream refactors
them:

- `nanobot/agent/tools/web.py` (provider dispatch / `WebSearchConfig` import)
- `nanobot/webui/settings_capabilities.py` (settings parsing moved here in #5321/#5323)
- `tests/tools/test_search_tools.py` (import ordering)
- `pyproject.toml` (optional-dependency list / type-checker settings)

Keep MST hunks small and localized in those files so merges stay mechanical.
After resolving, rerun:

```bash
uv run --no-sync pytest tests/tools/test_search_tools.py tests/webui/test_settings_api.py -q
uv run --no-sync ruff check nanobot/agent/tools/web.py nanobot/agent/tools/web_config.py nanobot/webui/settings_capabilities.py tests/tools/test_search_tools.py tests/webui/test_settings_api.py
```

## If the fork is ever retired

- The MST repo (`openmtx/meta-search-tool`) ships its own Agent Skill under
  `skills/`, which works without any nanobot changes.
- An out-of-tree tool plugin can register via the `nanobot.tools` entry point
  (it would be a separate tool name; plugin tools cannot shadow built-ins).
