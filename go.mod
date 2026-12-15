module github.com/metruzanca/gothic.run

go 1.26.0

require (
	github.com/alecthomas/chroma/v2 v2.27.0
	github.com/kaugesaar/lucide-go v0.39.0
	github.com/metruzanca/gothic v0.5.1-0.20261214223716-142455991d68
)

require (
	github.com/dlclark/regexp2/v2 v2.2.1 // indirect
	github.com/go-json-experiment/json v0.0.0-20260623181947-01eb4420fa68 // indirect
	go.lsp.dev/jsonrpc2 v1.0.1 // indirect
	go.lsp.dev/protocol v1.0.1 // indirect
	go.lsp.dev/uri v1.0.1 // indirect
	golang.org/x/mod v0.44.0 // indirect
	golang.org/x/sync v0.25.0 // indirect
	golang.org/x/tools v0.54.0 // indirect
)

tool github.com/metruzanca/gothic/cmd/gothic

replace github.com/metruzanca/gothic => ../gothic
