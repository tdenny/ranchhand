#!/usr/bin/env bash
# Builds the deployment package, infra/.build/api.zip (arm64, python3.13).
set -euo pipefail
cd "$(dirname "$0")/.."

PIP=backend/.venv/bin/pip
[ -x "$PIP" ] || PIP=pip

rm -rf infra/.build/package infra/.build/api.zip
"$PIP" install -r backend/requirements.txt \
    --target infra/.build/package \
    --platform manylinux2014_aarch64 \
    --implementation cp \
    --python-version 3.13 \
    --only-binary=:all: \
    --no-compile
cp -r backend/src/. infra/.build/package

cd infra/.build/package
export TZ=UTC LC_ALL=C
chmod -R u=rwX,go=rX .
find . -type f -exec touch -t 198001010000 {} +
find . -type f ! -path '*/__pycache__/*' | sort | zip -X -q ../api.zip -@
