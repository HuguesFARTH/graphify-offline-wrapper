#!/bin/bash
# Analyze a repo with graphify + Ollama, fully local.
#
# Modes:
#   - DOCKER (default): ollama containerized, graphify isolated from internet.
#   - HOST   (bypass) : use host Ollama instead of the container.
#
# Usage:
#   ./graphify-analyze.sh /path/to/repo [graphify options]
#   OUTPUT_PATH=./results ./graphify-analyze.sh /path/to/repo
#   OLLAMA_MODEL=llama3.1:8b ./graphify-analyze.sh /path/to/repo
#
#   # Bypass to host Ollama:
#   USE_HOST_OLLAMA=1 ./graphify-analyze.sh /path/to/repo
#   HOST_OLLAMA=192.168.1.5 ./graphify-analyze.sh /path/to/repo
set -euo pipefail

if [ -z "${1:-}" ]; then
    cat <<'USAGE'
Usage: graphify-analyze.sh /path/to/repo [graphify options]

Environment variables:
  OUTPUT_PATH       Output folder (default: ./graphify-out)
  OLLAMA_MODEL      Ollama model (default: lfm2.5:8b-a1b-q4_K_M)
  USE_HOST_OLLAMA=1 Bypass: use host Ollama instead of the container
  HOST_OLLAMA       Host Ollama IP/hostname (default: host.docker.internal)
USAGE
    exit 1
fi

REPO_PATH="$1"
shift
GRAPHIFY_ARGS="$@"
OUTPUT_PATH="${OUTPUT_PATH:-./graphify-out}"
OLLAMA_MODEL="${OLLAMA_MODEL:-lfm2.5:8b-a1b-q4_K_M}"

# Mode detection
if [ -n "${HOST_OLLAMA:-}" ] || [ "${USE_HOST_OLLAMA:-0}" = "1" ]; then
    HOST_TARGET="${HOST_OLLAMA:-host.docker.internal}"
    OLLAMA_URL="http://${HOST_TARGET}:11434"
    SERVICE="graphify-host"
    IS_HOST_MODE=1
else
    OLLAMA_URL="http://ollama:11434 (docker container)"
    SERVICE="graphify"
    IS_HOST_MODE=0
fi

# Resolve to absolute paths (Docker requires absolute paths for bind mounts)
REPO_PATH="$(cd "$REPO_PATH" && pwd)"
OUTPUT_PATH="$(mkdir -p "$OUTPUT_PATH" && cd "$OUTPUT_PATH" && pwd)"

echo "Repo     : $REPO_PATH"
echo "Output   : $OUTPUT_PATH"
echo "Model    : $OLLAMA_MODEL"
if [ "$IS_HOST_MODE" = "1" ]; then
    echo "Mode     : HOST (remote Ollama) -> $OLLAMA_URL"
    echo "           WARNING: graphify is no longer isolated from internet in this mode."
else
    echo "Mode     : DOCKER (ollama containerized, graphify isolated from internet)"
    echo "           First run pulls the model (~5.2 GB), then cached in the volume."
fi
echo "Analyze  : graphify extract repo --backend ollama $GRAPHIFY_ARGS"
echo "------------------------------------------------------------"

export REPO_PATH
export OUTPUT_PATH
export OLLAMA_MODEL
export HOST_OLLAMA  # empty in docker mode (only affects graphify-host)

docker compose run --rm \
    "$SERVICE" extract repo --backend ollama \
    --model "$OLLAMA_MODEL" \
    --out /workspace \
    $GRAPHIFY_ARGS

# In docker mode the ollama service stays up (warm cache).
# Stop it with: docker compose down
