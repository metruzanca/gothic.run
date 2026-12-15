# Laravel

[laravel-gothic](https://github.com/metruzanca/laravel-gothic) runs a gothic app
inside a [Laravel Go](https://laravel.com/go) application. gothic renders the
view, hydrates it in the browser, and runs the update loop. Laravel keeps the
parts it already owns: routes, middleware, sessions, CSRF, validation, models,
queues, mail, and the HTML shell.

The integration is pre-release. `laravel-gothic` pins a pseudo-version of gothic
`main` while the split settles, so installs follow `main` rather than a tagged
release.

## Quick start

### 1. Install the package

```sh
go get github.com/metruzanca/laravel-gothic
```

Add the package in `bootstrap/app.go`:

```go
package bootstrap

import (
	gothic "github.com/metruzanca/laravel-gothic"
	laravel "go.laravel.com"
)

func Options() laravel.Options {
	return laravel.Options{
		Packages: []laravel.Package{gothic.New()},
	}
}
```

`gothic.New()` registers the packaged layout and serves the client runtime and
generated modules at `/_gothic/`.

### 2. Write the app

```go
// app.go
package main

import (
	"context"

	"github.com/metruzanca/gothic"
	"github.com/metruzanca/gothic/html"
)

type Model struct {
	Count int
	Error string
}

type IncrementClicked struct{}
type Incremented struct{ Count int }
type Failed struct{ Message string }

type Procedures interface {
	gothic.RPCService
	Increment(ctx context.Context) (int, error)
}

func (m Model) Init() gothic.Cmd { return nil }

func (m Model) Update(msg gothic.Msg) (gothic.Model, gothic.Cmd) {
	switch msg := msg.(type) {
	case IncrementClicked:
		return m, func() gothic.Msg {
			count, err := Increment()
			if err != nil {
				return Failed{Message: err.Error()}
			}
			return Incremented{Count: count}
		}
	case Incremented:
		m.Count = msg.Count
		m.Error = ""
	case Failed:
		m.Error = msg.Message
	}
	return m, nil
}

func (m Model) View() gothic.Component { return App(m) }

func App(model Model) gothic.Component {
	return html.Div(
		nil,
		html.Button(html.Attrs{html.OnClick(IncrementClicked{})}, html.Static("Increment")),
		html.P(nil, html.Static("Count: "), html.Text(model.Count)),
		html.If(model.Error != "",
			html.P(nil, html.Text(model.Error)),
		),
	)
}
```

### 3. Render it and register the procedure

```go
//go:generate go run github.com/metruzanca/gothic/cmd/gothic generate .

// main.go
package main

import (
	"context"

	gothic "github.com/metruzanca/laravel-gothic"
	laravel "go.laravel.com"
	"go.laravel.com/config"
	"go.laravel.com/head"
	"go.laravel.com/routing"
	"go.laravel.com/web"
)

type procedures struct{}

func (procedures) Increment(ctx context.Context) (int, error) {
	session := gothic.Session(ctx)
	count, _ := session.Value[int]("count")
	count++
	session.Put("count", count)
	return count, nil
}

func page(r *web.Request) *web.Response {
	head.Merge(r.Context(), head.Head{Title: "Counter"})
	return gothic.Page(r, Model{})
}

func routes(route *routing.Router, _ *config.Config) {
	route.Get("/{path...}", page)
	RegisterProcedures(gothic.NewRegistrar(route), procedures{})
}

func main() {
	laravel.Run(laravel.Options{
		Packages: []laravel.Package{gothic.New()},
		Routes:   laravel.Routes{Web: routes, Health: "/up"},
	})
}
```

### 4. Generate and run

```sh
go generate .
go run .
```

`go generate` runs the gothic compiler and writes `app_gothic.go` and
`app_gothic.js` next to `app.go`. Commit both files. The generated Go embeds
the JavaScript with `//go:embed`, so it must exist at build time.

Open the app, click the button, and the procedure runs as a Laravel route.

## How the pieces fit

| Layer | Owns |
|---|---|
| Laravel | Routing, middleware, sessions, CSRF, models, validation, mail, queues, `head` metadata |
| laravel-gothic | The page response, the packaged layout, the procedure routes, the request bridge |
| gothic | The model, the view, hydration, the update loop, the client runtime, generated modules |

Laravel decides who may see a page and what data it has. gothic decides how the
page looks and how it changes in the browser.

### The two gothic packages

The app file imports the core package for `Cmd`, `Msg`, `RPCService`, and the
rest of the compiler surface:

```go
import "github.com/metruzanca/gothic"
```

Route and handler files import the adapter for `Page`, `NewRegistrar`, and the
request helpers:

```go
import gothic "github.com/metruzanca/laravel-gothic"
```

Both packages are named `gothic`. They live in different files and never need to
be imported together. A future release will collapse them into one identifier
for Laravel apps.

## Pages and the layout

`gothic.Page` takes the Laravel request and a gothic model. It builds the client
config from the session and the CSRF token, renders the app markup, and returns
a Laravel view response:

```go
func page(r *web.Request) *web.Response {
	head.Merge(r.Context(), head.Head{Title: "Todos"})
	return gothic.Page(r, Model{Items: todos.list(r.Session().ID())})
}
```

When a page has typed props, name it and let a builder turn the props into the
model:

```go
return gothic.PageWithProps(r, gothic.PageProps{
	Name:  "posts.show",
	Props: PostProps{Post: post},
}, buildModel)
```

The packaged view is `gothic::app`. It calls `{{head}}` and renders the app
markup, so Laravel's title, description, icons, and assets apply:

```html
<!doctype html>
<html lang="en">
<head>
{{head}}
</head>
<body>
{{.Markup}}
</body>
</html>
```

Copy it into the application to change the shell:

```sh
laravel vendor:publish gothic app
```

or create `resources/views/vendor/gothic/app.html`. The copy owns the wrapper:
keep `{{head}}` and `{{.Markup}}` and add navigation, scripts, or classes around
them.

If the app already has a layout, skip `gothic.Page` and render the markup into
it:

```go
markup, err := gothic.Markup(r, Model{})
if err != nil {
	return web.Fail(err)
}
return web.View("todos.index", PageData{Body: markup})
```

`Markup` returns `template.HTML` and requires a route in the web group so it can
read the session and CSRF token.

### Request-scoped state

Build the model from the request so a deep link renders the right state before
hydration:

```go
func page(r *web.Request) *web.Response {
	items := todos.list(r.Session().ID())
	return gothic.Page(r, Model{Items: items})
}
```

The host must send every path below the app to the same handler. The route in
the quick start does that with `/{path...}`.

## Procedures

`RegisterProcedures` is generated from the `Procedures` interface. It takes a
registrar, and the adapter mounts one `POST /_gothic/rpc/<name>` route per
procedure in the web group:

```go
RegisterProcedures(gothic.NewRegistrar(route), procedures{})
```

Each procedure gets the session, CSRF protection, Laravel's error handling, and
tracing. The generated client stub calls the route, decodes the result, and
returns it as a typed value or an error.

A procedure takes one typed argument or none. The generated client stub takes
that value, and the server binds it before calling the implementation. A struct
argument with a `Rules` method is validated by Laravel first.

### Sessions and users

The procedure context carries the Laravel request:

```go
type AddArgs struct {
	Text string `json:"text"`
}

func (f *AddArgs) Rules() validation.Rules {
	return validation.For(f, rule.Field(&f.Text, rule.Required, rule.Max(200)))
}

func (procedures) Add(ctx context.Context, args AddArgs) (Item, error) {
	text := strings.TrimSpace(args.Text)
	if text == "" {
		return Item{}, gothic.Invalid("invalid_argument", "write something first", map[string]string{
			"text": "required",
		})
	}
	return todos.add(gothic.Session(ctx).ID(), text), nil
}
```

`gothic.Session(ctx)` returns the session for the request.
`gothic.User[models.User](ctx)` returns the authenticated user, or `nil` for a
guest. To link to a named Laravel route, use
`gothic.RouteURL(ctx, "posts.show", "post", &post)`. `User` requires the auth middleware that loads the user, so use it only
on routes that have it.

### Errors

A failed `Rules` check returns a `422` with Laravel's field messages in
`fields`. Return `gothic.Invalid` for errors that are not field validation, or
any `*gothic.Error` to pick the status, the machine code, and per-field
messages:

```go
return Item{}, &gothic.Error{
	Status:  http.StatusConflict,
	Code:    "already_exists",
	Message: "that item is already on the list",
}
```

The client receives the envelope the runtime understands:

```json
{
  "error": {
    "code": "invalid_argument",
    "message": "write something first",
    "fields": { "text": "required" }
  }
}
```

Plain errors become a `500` with a generic message, so database errors and
internal details stay out of the browser.

### Forms without JavaScript

The same procedure accepts a url-encoded form. With `Rules`, Laravel redirects
back with flashed errors, so a Laravel view can show them next to the input:

```html
<form method="post" action="/_gothic/rpc/Add">
	{{csrfField}}
	<input name="text" value="{{old "text" .}}">
	{{with error "text"}}<p>{{.}}</p>{{end}}
	<button>Add</button>
</form>
```

Fields map to the args struct by JSON name. Fields whose names start with `_`
are reserved for the CSRF token and `_redirect`. On success the registrar
redirects to `_redirect`, else the referer, else `/`. This is the fallback when
hydration fails or JavaScript is off; the client uses the same route with JSON.

## CSRF and assets

The page config carries Laravel's session token, and the client sends it as
`X-CSRF-TOKEN`. Laravel's `ValidateCSRFToken` accepts that header, so procedure
calls pass the web group's protection. Same-origin fetches also pass the
`Sec-Fetch-Site` check, and the header is the second line of defense.

`gothic.New()` serves the runtime and generated modules from `/_gothic/` in the
bare group, without a session or a CSRF cookie. The generated module and the
runtime resolve their own relative URLs, so no asset configuration is needed.

## Development

Add the generator to the app:

```go
//go:generate go run github.com/metruzanca/gothic/cmd/gothic generate .
```

Run Laravel's serve command as usual. After changing a view file, run
`go generate ./...` and restart the server so it picks up the new Go.

There is no watch mode yet. `gothic dev` belongs to the standalone
[Cathedral](https://github.com/metruzanca/cathedral) host, not to a Laravel app.

## The TodoMVC example

[`example/todomvc`](https://github.com/metruzanca/laravel-gothic/tree/main/example/todomvc)
is a TodoMVC on Laravel Go. It keeps one list per session, runs two procedures,
and renders a keyed list from a request-scoped model.

```sh
git clone https://github.com/metruzanca/laravel-gothic
cd laravel-gothic/example/todomvc
cp .env.example .env
# set APP_KEY to the output of: openssl rand -base64 32
go generate .
go run .
```

## Limits

- laravel-gothic is pre-release. It has no version tags yet, so `go get` resolves
  a pseudo-version from `main`.
- The app server is Laravel's. gothic no longer ships a server, router, session,
  or auth. Cathedral provides those for standalone Go apps.
- Pages render through one app model. Use `PageWithProps` and `<a visit>` for
  server-routed pages; there is no page-per-route component registry yet.
- The app file and handler files use two packages named `gothic`. They never
  meet in one file, but the compiler alias that unifies them is still to come.
- `gothic generate` is a separate step from the build. There is no Laravel
  command or watch integration yet.

## Where next

- [laravel-gothic](https://github.com/metruzanca/laravel-gothic) for the package,
  the view, and the TodoMVC.
- [The gothic guide](/guide/quickstart) for models, messages, and views.
- [Syntax](/syntax) for the full view grammar.
- [Cathedral](https://github.com/metruzanca/cathedral) for gothic without
  Laravel.
