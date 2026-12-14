#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

version="$(go list -m -f '{{.Version}}' github.com/metruzanca/gothic)"
if [ -z "$version" ]; then
	echo "cannot find the pinned gothic version in go.mod" >&2
	exit 1
fi

if [ -n "${GOTHIC_SRC:-}" ]; then
	src="$GOTHIC_SRC"
else
	go mod download github.com/metruzanca/gothic
	src="$(go list -m -f '{{.Dir}}' github.com/metruzanca/gothic)"
fi

if [ ! -f "$src/README.md" ] || [ ! -d "$src/docs" ]; then
	echo "gothic source ${src} does not contain README.md and docs/" >&2
	exit 1
fi

if [ -d content ]; then
	chmod -R u+w content
	rm -rf content
fi
mkdir -p content
cp "$src/README.md" content/README.md
cp -R "$src/docs" content/docs

# Pages that belong to the site itself, not to the gothic release.
if [ -d pages ]; then
	cp -R pages content/pages
fi
chmod -R u+w content

echo "synced gothic ${version} markdown into content/"
