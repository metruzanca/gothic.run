package taste

import (
	"github.com/metruzanca/gothic"
	. "github.com/metruzanca/gothic/html" //nolint:staticcheck // Mirrors the README example.
)

type Model struct {
	Count   int
	History []string
}

type Increment struct{}

func (m Model) Init() gothic.Cmd { return nil }

func (m Model) Update(msg gothic.Msg) (gothic.Model, gothic.Cmd) {
	switch msg.(type) {
	case Increment:
		m.Count++
		m.History = append(m.History, "click")
	}
	return m, nil
}

func (m Model) View() gothic.Component { return App(m) }

func App(model Model) gothic.Component {
	return Main(
		Attrs{Class("app")},
		H1(nil, Static("Hello, gothic")),
		Button(
			Attrs{OnClick(Increment{})},
			Static("Count: "), Text(model.Count),
		),
	)
}
