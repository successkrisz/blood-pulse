#!/usr/bin/env bash
# Emit only validated values, suitable for GITHUB_OUTPUT.
set -euo pipefail

tag=${1:?expected a version tag}
number='(0|[1-9][0-9]*)'
identifier="($number|[0-9]*[A-Za-z-][0-9A-Za-z-]*)"
core="$number\.$number\.$number"
suffix="(-$identifier(\.$identifier)*)?"
metadata='(\+[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?'
pattern="^v?($core)$suffix$metadata$"
if [[ ! $tag =~ $pattern ]]; then
    echo "Expected a version tag such as v1.2.3 or v1.2.3-rc.1" >&2
    exit 1
fi
printf 'version=%s\n' "${BASH_REMATCH[1]}"
if [[ ${tag%%+*} == *-* ]]; then
    echo 'prerelease=true'
else
    echo 'prerelease=false'
fi
