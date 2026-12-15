package taste

import (
	"context"

	"github.com/metruzanca/gothic"
	. "github.com/metruzanca/gothic/html" //nolint:staticcheck // Mirrors the README example.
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
