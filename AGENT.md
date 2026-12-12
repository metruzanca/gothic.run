# gothic.run

The documentation site for [gothic](https://github.com/metruzanca/gothic),
served at <https://gothic.run>. It is a gothic app that renders markdown at
startup and returns static HTML.

## Content

Two roots feed `content/`, which is gitignored:

- **Synced**: `make docs` clones the gothic tag pinned in `go.mod` and copies
  its `README.md` and `docs/` into `content/`. Do not edit synced markdown
  here; edit it in the gothic repository, release a tag, and bump the pin.
- **Site-owned**: `pages/` is tracked in this repository and copied into
  `content/pages/` after the sync. Integration guides live here, such as
  `pages/guides/laravel.md` at `/guides/laravel`.

`sources` in `content.go` maps each markdown file to a route, a title, and a
sidebar group. The order of `sources` drives the sidebar and the previous and
next links. Set `Local: true` on a `pages/` source so its edit link points at
this repository instead of the gothic tag.

The `Dockerfile` bypasses `make docs`: it clones the pinned tag into the image
and copies `pages/` separately. Keep the two paths in sync when adding a root.

## Writing pages

- Use absolute site routes for internal links (`/guide/quickstart`, `/syntax`).
  Relative links resolve against the source path, and a `pages/` file has no
  sibling in the pinned docs.
- Use `templ` fences for gothic apps. The highlighter splits the Go prelude
  from the view at the first top-level `view` line.
- Do not claim features that do not exist. The Laravel guide notes the
  pre-release status and the missing server-routed pages.

## Verification

```sh
mise run check
```

The task formats with goimports, lints, shellchecks the sync script, and runs
`make test`. `TestInternalLinks` crawls every source route and fails on an
internal link that is not 200, so it needs synced content. CI runs the same
checks plus `docker build`.

## Deploy

A push to `main` deploys through Railway, which builds the `Dockerfile`. The
service listens on `PORT` and serves `/healthz`.

## Repositories

- [gothic](https://github.com/metruzanca/gothic): the UI layer.
- [cathedral](https://github.com/metruzanca/cathedral): the standalone host.
- [laravel-gothic](https://github.com/metruzanca/laravel-gothic): the Laravel Go
  integration behind `/guides/laravel`.
