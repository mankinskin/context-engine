#!/bin/bash
set -euo pipefail
set -x

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$repo_root"


ticket init --index-root "$repo_root/.workflow-tools/ticket"
spec init --index-root "$repo_root/.workflow-tools/spec"

# bash "$repo_root/scripts/init-copilot-cli.sh"
