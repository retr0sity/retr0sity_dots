#!/bin/bash
# Runs the same checks as GitHub on this computer. Needs Linux (WSL works too).
cd "$(dirname "$0")/.."
failed=()

node ci/check-repo.js || failed+=('repository check')
(for f in *.sh; do bash -n "$f" || exit 1; done) || failed+=('Install scripts can be read')
shellcheck -S error *.sh || failed+=('Install scripts have no errors')
node --test tests/dots.test.js || failed+=('Settings')

if [ ${#failed[@]} -gt 0 ]; then printf 'FAILED: %s\n' "${failed[@]}"; exit 1; fi
echo 'Everything passed'
