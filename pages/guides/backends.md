# Backends

Gothic is the UI part of a full-stack Go app. It renders on the server, hydrates
in the browser, and runs the update loop. A backend host provides routing,
sessions, auth, and data. Use the one you already run; you do not have to swap
your server for gothic.

## Laravel Go

[laravel-gothic](https://github.com/metruzanca/laravel-gothic) plugs gothic into
a Laravel Go application. Laravel keeps its routes, middleware, sessions, CSRF,
models, validation, mail, and head metadata; gothic owns the page, the update
loop, and the procedure endpoints. Read the [Laravel guide](/guides/laravel).

## Cathedral

[Cathedral](https://github.com/metruzanca/cathedral) is the in-house minimalist
host: a chi server, middleware, sessions, auth, health checks, and runnable
examples. It is the reference host and the smallest complete app you can run
with gothic. It is not a framework competitor; it exists so gothic has a home
without a larger backend.

## Your own backend

Any `net/http` server works. Mount the parts you need:

```go
app := gothic.NewApp(model)
doc := gothic.Document{Title: "My app"}

mux := http.NewServeMux()
mux.Handle("GET /_gothic/{path...}", gothic.Assets())
mux.Handle("POST /_gothic/rpc/{name}", gothic.RPC(procedures))
mux.Handle("GET /{path...}", gothic.PageHandler(app, doc))
```

`gothic.Handler(app, procedures, doc)` composes the same three on a stdlib mux.
With chi, register the same handlers on a chi router. When you own the HTML
shell, `App.Render` writes just the app markup; `App.RenderDocument` writes a
full page.

Procedures are declared in the app and registered with any
`gothic.ProcedureRegistrar`. The built-in RPC handler, Cathedral, and
laravel-gothic all implement it.

## What stays yours

Your backend keeps:

- routing and middleware,
- sessions and auth,
- models, validation, and the database,
- mail, queues, and the rest of the server.

Gothic handles:

- server rendering and hydration,
- client state and the update loop,
- typed procedure calls,
- documents, modules, and assets.
