# Hardened image for mariana. Build: docker build --build-arg APP_VERSION=$(git describe --tags --always) -t mariana .
# Base images are pinned by digest; bump them deliberately.
FROM cgr.dev/chainguard/go:latest@sha256:e88610edf0ce96b931e3450fa32efeac744e07add006ed79f3c299de11a28e8d AS builder

WORKDIR /workdir

COPY go.mod go.sum ./
RUN go mod download && go mod verify

COPY . .
ARG APP_VERSION=dev
RUN CGO_ENABLED=0 go build -trimpath -buildvcs=false -ldflags="-s -w -X main.AppVersion=${APP_VERSION}" -o /app .

# --- Runtime: no shell, no package manager, only the static binary ---
FROM cgr.dev/chainguard/static:latest@sha256:9616212efb30553fb3426d2ce6dc82ff0c0199b209052683a76401331b654b80

COPY --from=builder /app /app

# Numeric so Kubernetes runAsNonRoot can verify it.
USER 65532:65532

ENV APP_ENV=production APP_PORT=8080

EXPOSE 8080

# No shell or curl here to run a probe; probe from the orchestrator.
HEALTHCHECK NONE

# DB_DSN is required and must come from the runtime (secret), never the image.
ENTRYPOINT ["/app"]
CMD ["serve"]
