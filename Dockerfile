FROM golang:1.25.1-alpine AS builder
RUN apk add --no-cache git make ca-certificates

# Set working directory
WORKDIR /app

COPY applicationcode/Server/MuchToDo/go.mod applicationcode/Server/MuchToDo/go.sum ./

RUN go mod download

# Copy the entire application source
COPY applicationcode/Server/MuchToDo/ .


RUN CGO_ENABLED=0 GOOS=linux go build \
    -a -installsuffix cgo \
    -ldflags="-w -s" \
    -o main ./cmd/api


FROM alpine:latest

RUN apk --no-cache add ca-certificates tzdata


RUN addgroup -g 1000 appgroup && \
    adduser -D -u 1000 -G appgroup appuser

# Set working directory
WORKDIR /home/appuser/app


COPY --from=builder /app/main .


RUN cp /app/.env* ./ 2>/dev/null || true


# Change ownership of all files to non-root user
RUN chown -R appuser:appgroup /home/appuser/app

# Switch to non-root user
# All commands after this run as appuser, not root
USER appuser

EXPOSE 8080


HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://localhost:${PORT:-8080}/health || exit 1

# Command to run when container starts
CMD ["./main"]




