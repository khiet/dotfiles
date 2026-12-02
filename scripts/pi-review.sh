#!/usr/bin/env bash
# Read-only code review under pi, for wrap_up.
#
# Usage: pi-review.sh <base-ref> [spec-file]
#
# The caller picks the base ref, so that pi and the caller's own review
# read the same diff.
#
# This script only builds the review prompt; pi-consult.sh runs pi. So the
# caller sees that script's stdout (pi's report), stderr, and exit codes,
# which its header lists.
#
# The code-review skill normally starts one subagent per review axis. pi
# cannot do that here, because pi-consult.sh gives it no subagent tool.
# The prompt therefore tells pi to run both axes itself.
set -uo pipefail

base=${1:-}
spec=${2:-}

if [[ -z $base ]] || ! git rev-parse --verify --quiet "$base^{commit}" >/dev/null; then
  echo "base ref does not resolve: ${base:-<missing>}" >&2
  exit 2
fi

if [[ -n $spec && ( ! -f $spec || ! -r $spec ) ]]; then
  echo "spec file is not readable: $spec" >&2
  exit 2
fi

prompt="/skill:code-review Review with $base as the fixed point. "
if [[ -n $spec ]]; then
  prompt+="The attached file is the spec. "
else
  prompt+="There is no spec; report the Spec axis as unavailable. "
fi
prompt+="Run both review axes yourself, one after the other. Report findings in the skill's normal report format."

exec "$(dirname "$0")/pi-consult.sh" ${spec:+"$spec"} <<<"$prompt"
