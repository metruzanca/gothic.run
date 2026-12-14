# syntax=docker/dockerfile:1

FROM golang:1.26-alpine AS build

RUN apk add --no-cache ca-certificates
WORKDIR /src

COPY go.mod go.sum ./
RUN go mod download

# Render the markdown from the exact gothic version the site is built against.
RUN set -eux; \
	dir="$(go list -m -f '{{.Dir}}' github.com/metruzanca/gothic)"; \
	mkdir -p /gothic; \
	cp "$dir/README.md" /gothic/README.md; \
	cp -R "$dir/docs" /gothic/docs

COPY . .
RUN go generate ./...
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-w -s" -o /out/gothic.run .

FROM alpine:3.22

RUN adduser -D -u 10001 app
WORKDIR /app

COPY --from=build /out/gothic.run ./gothic.run
COPY --from=build /gothic/README.md ./content/README.md
COPY --from=build /gothic/docs ./content/docs
COPY --from=build /src/pages ./content/pages

ENV PORT=8080
ENV DOCS_DIR=/app/content

USER app
EXPOSE 8080

CMD ["./gothic.run"]
