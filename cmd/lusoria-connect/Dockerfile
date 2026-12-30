# syntax=docker/dockerfile:1
# The rendezvous service (internal/connect). Build from the repository root:
#   docker build -f cmd/lusoria-connect/Dockerfile .

FROM --platform=$BUILDPLATFORM golang:1.26-alpine AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY cmd/lusoria-connect ./cmd/lusoria-connect
COPY internal/connect ./internal/connect
COPY internal/version ./internal/version
ARG VERSION=dev
ARG TARGETOS TARGETARCH
RUN CGO_ENABLED=0 GOOS=$TARGETOS GOARCH=$TARGETARCH go build -trimpath \
    -ldflags "-s -w -X github.com/yeixio/lusoria/internal/version.Version=${VERSION}" \
    -o /out/lusoria-connect ./cmd/lusoria-connect

FROM gcr.io/distroless/static-debian12:nonroot
COPY --from=build /out/lusoria-connect /lusoria-connect
EXPOSE 8080
ENTRYPOINT ["/lusoria-connect"]
