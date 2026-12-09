#!/usr/bin/env bash
# Installs the toolchain the Makefile needs, then smoke-tests it.
# Runs once, when the dev container (or Codespace) is created.
set -euo pipefail

echo "== apt: make, fswatch"
sudo apt-get update
sudo apt-get install -y --no-install-recommends make fswatch

echo "== npm: Quint"
npm install -g @informalsystems/quint@0.35.0

echo "== go: lmt (extracts code from the literate specs)"
go install github.com/driusan/lmt@v0.0.0-20210421124901-62fe18f2f6a6

echo "== smoke test (also downloads Quint's Rust evaluator)"
make typecheck
make test

echo "== ready: quint $(quint --version)"
