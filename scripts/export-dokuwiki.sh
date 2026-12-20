#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  echo "Usage: $0 [output.tar]" >&2
}

if (($# > 1)); then
  usage
  exit 2
fi

remote=root@drillpress.hal9k.dk
container=dokuwiki
output=${1:-"dokuwiki-export-$(date -u +%Y%m%dT%H%M%SZ).tar"}

if [[ -e "$output" || -L "$output" ]]; then
  echo "Output already exists: $output" >&2
  exit 1
fi

for command in ssh tar mktemp; do
  if ! command -v "$command" >/dev/null 2>&1; then
    echo "Required command not found: $command" >&2
    exit 1
  fi
done

tmp=$(mktemp "${output}.part.XXXXXX")
trap 'rm -f "$tmp"' EXIT

echo "Fetching $container:/storage/data from $remote"
ssh -T "$remote" docker cp "$container:/storage/data" - > "$tmp"

if ! tar -tf "$tmp" >/dev/null; then
  echo "The received DokuWiki export is not a valid tar archive" >&2
  exit 1
fi

mv "$tmp" "$output"
trap - EXIT
echo "Export saved to $output"
