<p align="center">
  <img src="assets/gothic-wordmark.svg" alt="Gothic" width="260">
</p>

Gothic is the UI part of a full-stack Go app. It gives you the pieces you would
otherwise use Next.js for, server rendering, hydration, client state, typed
server functions, documents, and assets, and lets you add them to the backend
you already run.

Gothic uses a superset of Go, similar to [Templ](https://github.com/a-h/templ),
to add syntax sugar for views, the way popular JavaScript frameworks like React
and Svelte do. It compiles to Go for server rendering and to JavaScript for the
browser. There is no WebAssembly.

Keep your server, router, sessions, auth, and database. Gothic is not a server,
a router, or an auth system. Bring the backend you already run:

- **Laravel Go** with [laravel-gothic](https://github.com/metruzanca/laravel-gothic):
  keep Laravel's routes, sessions, CSRF, models, validation, mail, and head
  metadata. See the [Laravel guide](https://gothic.run/guides/laravel).
- **Cathedral** is the in-house minimalist host: a chi server, sessions, auth,
  and runnable examples. See the [backend guide](https://gothic.run/guides/backends).
- **Your own backend**: mount gothic on any chi or `net/http` server with
  `gothic.Handler`, `gothic.PageHandler`, and `gothic.Assets`. See the
  [backend guide](https://gothic.run/guides/backends).

## Goals

- **Full-stack UI in Go** Server rendering, hydration, client state, and
  server calls from one view language.
- **One language** Go on the server and in the browser, compiled from one view.
- **Simplicity** Readable output and explicit data flow.
- **No virtual DOM** Compiled bindings patch text, attributes, branches, and
  keyed lists directly.
- **For humans and AI agents** Plain Go, readable output, and errors with
  source context and hints, so people and agents can both read, edit, and
  contribute.

## A taste

```go
package app

import (
	"context"

	"github.com/metruzanca/gothic"
	. "github.com/metruzanca/gothic/html"
)

type Model struct {
	Count       int
	ServerCount int
	History     []string
}

type Increment struct{}
type IncrementServerClicked struct{}
type ServerIncremented struct{ Count int }
type ServerFailed struct{ Message string }

type Procedures interface {
	gothic.RPCService
	IncrementServer(ctx context.Context) (int, error)
}

func (m Model) Init() gothic.Cmd { return nil }

func (m Model) Update(msg gothic.Msg) (gothic.Model, gothic.Cmd) {
	switch msg := msg.(type) {
	case Increment:
		m.Count++
		m.History = append(m.History, "client")
	case IncrementServerClicked:
		return m, func() gothic.Msg {
			count, err := IncrementServer()
			if err != nil {
				return ServerFailed{Message: err.Error()}
			}
			return ServerIncremented{Count: count}
		}
	case ServerIncremented:
		m.ServerCount = msg.Count
		m.History = append(m.History, "server")
	case ServerFailed:
		m.History = append(m.History, msg.Message)
	}
	return m, nil
}

func (m Model) View() gothic.Component {
	return App(m)
}

func App(model Model) gothic.Component {
	return Main(
		Attrs{Class("app")},
		H1(nil, Static("Hello, gothic")),
		Div(
			Attrs{Class("counters")},
			Button(
				Attrs{OnClick(Increment{})},
				Static("Client count: "), Text(model.Count),
			),
			Button(
				Attrs{OnClick(IncrementServerClicked{})},
				Static("Server count: "), Text(model.ServerCount),
			),
		),
	)
}
```

`go build` checks views like any other Go code. `gothic generate .` emits only
the client JavaScript module and a small Go glue file for embed registration,
procedure registration, and client procedure stubs.

Render it from any handler:

```go
s := gothic.NewApp(Model{})

mux.Handle("GET /_gothic/{path...}", gothic.Assets())
mux.HandleFunc("GET /{path...}", func(w http.ResponseWriter, r *http.Request) {
	if err := s.RenderDocument(w, r, gothic.DefaultDocument()); err != nil {
		http.Error(w, err.Error(), http.StatusInternalServerError)
	}
})
```

## Development

`gothic dev .` watches sources, regenerates, rebuilds, and soft-reloads the
browser. The page keeps its model, form values, focus, scroll, and stateful
component state. Generator and build errors appear in a browser overlay while
the previous build keeps serving.

## UI kit

The optional UI kit is a separately versioned Go module:

```sh
go get github.com/metruzanca/gothic/ui
```

See [ui/README.md](ui/README.md) and the Gothicbook demo in
[cathedral/examples/gothicbook](https://github.com/metruzanca/cathedral/tree/main/examples/gothicbook).

## Status

Early, working proof of concept. Server rendering, hydration, the update loop,
typed procedures, pure and stateful components, conditionals, keyed lists,
routing helpers, documents, an installable UI kit, and browser interop work
end to end. Hosts and examples live in the repositories below.

- [Cathedral](https://github.com/metruzanca/cathedral): the reference host,
  sessions, auth, and examples.
- [laravel-gothic](https://github.com/metruzanca/laravel-gothic): the Laravel Go
  integration.

## Credits

The gothic logo mark and wordmark are by [Mackenzie Child](https://mackenziechild.me)
([X](https://x.com/mackenziechild)). See [CREDITS.md](CREDITS.md).

## Learn more

Start with the [quickstart guide](docs/guide/01-quickstart.md).

Guide:

- [State and commands](docs/guide/02-state.md)
- [Components](docs/guide/03-components.md)
- [Routing and documents](docs/guide/04-routing.md)
- [Browser interop](docs/guide/05-browser.md)
- [Long lists](docs/guide/06-long-lists.md)
- [Architecture](docs/guide/07-architecture.md)

Reference:

- [Modules](docs/MODULES.md)
- [Syntax](docs/SYNTAX.md)
- [Known limitations](docs/KNOWN_LIMITATIONS.md)
- [Roadmap](docs/PLAN.md)
- [Pitch](docs/PITCH.md)
- [Releasing](docs/RELEASING.md)
