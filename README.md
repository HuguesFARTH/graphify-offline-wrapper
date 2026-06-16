# Graphify Offline Docker

Local code analysis with [graphify](https://github.com/safishamsi/graphify) + **Ollama** (GPU), with **strict network isolation**: graphify **never** has internet access; only Ollama can download models.

## Architecture

| Network | Type | Services | Internet |
|---------|------|----------|----------|
| `backend` | `internal: true` | ollama, ollama-pull, graphify | Blocked |
| `egress` | normal bridge | ollama only | Allowed |

```
              ┌──────────┐
  internet ──│  ollama  │── backend (internal)
              └────┬─────┘     │
           ┌───────┴──────┐ ┌──▼──────────┐
           │   graphify   │ │ ollama-pull │
           │ (isolated)   │ │ (one-shot)  │
           └──────────────┘ └─────────────┘
```

## Requirements

- Docker + Compose v2
- nvidia-container-toolkit (GPU)
- ~7 GB (image + model)

## Build

```bash
docker compose build
```

## Usage

```bash
./graphify-analyze.sh /path/to/repo
OUTPUT_PATH=./results ./graphify-analyze.sh /path/to/repo
OLLAMA_MODEL=qwen3.5:9b ./graphify-analyze.sh /path/to/repo
```

The first run downloads the model via ollama, then it is persisted in the `ollama-cache` volume.

## Output

`graphify-out/` contains: `graph.json` (full graph), `manifest.json`, `cache/`.

## Variables

| Variable | Default | Role |
|----------|---------|------|
| `OUTPUT_PATH` | `./graphify-out` | Output folder |
| `OLLAMA_MODEL` | `lfm2.5:8b-a1b-q4_K_M` | Ollama model |

---

## Graphify — Explore the graph

Once extraction is complete, the graph is queryable via the graphify commands.

### Main commands

```bash
graphify query "<question>"           # BFS traversal, broad context
graphify query "<question>" --dfs     # DFS traversal, trace a path
graphify explain "<concept>"          # Explain a node + its neighbors
graphify path "A" "B"                 # Shortest path between two concepts
graphify affected "X"                 # Reverse traversal: impact of X
graphify diagnose multigraph          # Detect duplicate edges
```

All commands accept `--graph <path>` (default: `graphify-out/graph.json`).

### Visualizations & exports

```bash
graphify tree --graph graph.json      # Collapsible D3 HTML tree
graphify export callflow-html         # Mermaid architecture HTML
graphify export obsidian              # Obsidian vault (one md per node)
graphify export neo4j --push bolt://… # Push to Neo4j / FalkorDB
graphify export svg                   # SVG (Notion, GitHub)
graphify export graphml               # GraphML (Gephi, yEd)
graphify export wiki                  # Navigable wiki (index.md)
python -m graphify.serve graph.json   # MCP server for agents
```

### Workflow

```bash
graphify watch <path>        # Auto-rebuild AST on code changes (no LLM)
graphify update <path>       # Incremental re-extraction (changed files)
graphify add <url>           # Add web content (YouTube, arXiv, PDF, pages)
graphify merge-graphs g1 g2  # Merge multi-repo graphs
graphify global add g.json   # Add to the global graph (~/.graphify/)
graphify benchmark           # Measure token reduction vs brute force
```

### Skills for AI assistants

Install graphify as a skill in your assistant so it queries the graph automatically:

```bash
graphify opencode install    # OpenCode (AGENTS.md + plugin)
graphify claude install      # Claude Code (CLAUDE.md + hook)
graphify cursor install      # Cursor (.cursor/rules/)
graphify vscode install      # VS Code Copilot Chat
```

Also supports: Codex, Copilot CLI, Aider, and 10+ other platforms.

### Git hooks

```bash
graphify hook install     # Auto-rebuild the graph post-commit
graphify hook status      # Check the installation
graphify hook uninstall   # Remove the hooks
```

### Reference documentation

The full docs extracted from graphify are in [`docs/`](docs/):
- [`skill-opencode.md`](docs/skill-opencode.md) — Full OpenCode skill (pipeline, extraction, clustering)
- [`references/query.md`](docs/references/query.md) — Query, path, explain (BFS/DFS traversals)
- [`references/exports.md`](docs/references/exports.md) — Neo4j, FalkorDB, SVG, GraphML, MCP, wiki
- [`references/add-watch.md`](docs/references/add-watch.md) — URL add, folder watch
- [`references/hooks.md`](docs/references/hooks.md) — Git hooks
- [`references/update.md`](docs/references/update.md) — Incremental update, cluster-only
- [`references/extraction-spec.md`](docs/references/extraction-spec.md) — Extraction spec (JSON schema, rules)

---

## Host mode — host Ollama

Use the host's native Ollama instead of the Docker container.

### Setup

1. Environment variable: `OLLAMA_HOST=0.0.0.0:11434` + restart Ollama
2. Firewall: open port 11434
3. Pull the model: `ollama pull <model>`

### Run

```bash
USE_HOST_OLLAMA=1 ./graphify-analyze.sh /path/to/repo
HOST_OLLAMA=192.168.1.5 ./graphify-analyze.sh /path/to/repo
```

In host mode, graphify runs on `hostnet` (bridge with a gateway) — it is no longer strictly isolated from internet. This is the trade-off of the bypass.
