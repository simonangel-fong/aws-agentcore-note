#!/usr/bin/env bash
# Install the agent and its ARM64 Linux dependencies in build/
set -euo pipefail
cd "$(dirname "$0")"

AGENT_DIR=../../agentcore-cli/RuntimeProject/app/agent

rm -rf build
mkdir build

# locked dependencies, without the agent project itself
uv export --project "$AGENT_DIR" --frozen --no-default-groups --no-emit-project \
  --output-file build/requirements.txt --quiet

uv pip install -r build/requirements.txt \
  --target build \
  --python-platform aarch64-manylinux2014 \
  --python-version 3.14 \
  --only-binary=:all:

# uv writes the local Python path in the scripts: use the Python of the Runtime instead
sed -i '1s|^#!.*python.*$|#!/usr/bin/env python3|' build/bin/*

# agent code
cp -r "$AGENT_DIR"/{main.py,parse.py,memory,model} build/
find build -type d -name __pycache__ -prune -exec rm -rf {} +
