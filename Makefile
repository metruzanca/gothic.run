.PHONY: docs clean-generated generate test run build

docs:
	./scripts/sync-docs.sh

clean-generated:
	find . -path ./.git -prune -o -type f \( -name '*_gothic.go' -o -name '*_gothic.js' \) -exec rm -f {} +

generate: clean-generated
	go generate ./...

test: generate docs
	go test ./...

run: generate docs
	go run .

build: generate
	go build -o gothic.run .
