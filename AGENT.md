# gothic.run

The documentation site for [gothic](https://github.com/metruzanca/gothic),
served at <https://gothic.run>. It is a gothic app mounted on a plain
`net/http` mux in `main.go`, rendering markdown at startup and returning static
HTML.

## Positioning

The landing page must make the integration model obvious before anything else:
gothic is the UI part of a full-stack Go app, the pieces you would otherwise
use Next.js for (server rendering, hydration, client state, typed server
functions, documents, assets), and you add it to the backend you already run.
Name the three paths: Laravel Go through laravel-gothic, Cathedral as the
in-house minimalist host, and your own chi or `net/http` backend. Never describe
gothic as batteries-included or as a framework you swap your server for.

## Content

Two roots feed `content/`, which is gitignored:

- **Synced**: `make docs` downloads the gothic module pinned in `go.mod` (a tag
  or a pseudo-version) and copies its `README.md` and `docs/` from the module
  cache into `content/`. Do not edit synced markdown here; edit it in the gothic
  repository and bump the pin.
- **Site-owned**: `pages/` is tracked in this repository and copied into
  `content/pages/` after the sync. The integration guides live here:
  `pages/guides/backends.md` at `/guides/backends` and `pages/guides/laravel.md`
  at `/guides/laravel`.

`gothicVersion` resolves a pseudo-version to its commit hash so the footer and
edit links point at a real GitHub ref.

`sources` in `content.go` maps each markdown file to a route, a title, and a
sidebar group. The order of `sources` drives the sidebar and the previous and
next links. Set `Local: true` on a `pages/` source so its edit link points at
this repository instead of the gothic tag.

The landing page detects the code block under the `A taste` heading and embeds
the live `/taste` counter demo below it. The demo is the real gothic app in
`taste/` with a client counter; docs pages stay static.

The `Dockerfile` bypasses `make docs`: it copies the pinned module's `README.md`
and `docs/` from the module cache into the image and copies `pages/` separately.
Keep the two paths in sync when adding a root.

## Writing pages

- Use absolute site routes for internal links (`/guide/quickstart`, `/syntax`).
  Relative links resolve against the source path, and a `pages/` file has no
  sibling in the pinned docs.
- Use `go` fences for gothic apps.
- Do not claim features that do not exist. The Laravel guide notes the
  pre-release status. Check snippets against the current gothic and
  laravel-gothic APIs before publishing.

## Verification

```sh
mise run check
```

The task formats with goimports, lints, shellchecks the sync and live-check
scripts, and runs `make test`. `make generate` deletes generated view artifacts
first so every check exercises a clean generation, matching the Docker build.
`TestInternalLinks` crawls every source route and fails on an internal link that
is not 200, so it needs synced content. CI runs the same checks plus
`docker build`.

## Deploy

A push to `main` deploys through Railway, which builds the `Dockerfile`. The
service listens on `PORT` and serves `/healthz`.

After pushing, verify the latest Railway deployment reaches `SUCCESS`. If it
fails, check the build logs or deployment diagnosis. Then run:

```sh
mise run check-live
```

This checks `/healthz`, `/`, `/taste`, `/guide/quickstart`, and
`/guide/procedures` on the deployed site.

## Repositories

- [gothic](https://github.com/metruzanca/gothic): the full-stack UI layer.
- [gothic.run](https://github.com/metruzanca/gothic.run): this site.
- [cathedral](https://github.com/metruzanca/cathedral): the minimalist host.
- [laravel-gothic](https://github.com/metruzanca/laravel-gothic): the Laravel Go
  integration behind `/guides/laravel`.
