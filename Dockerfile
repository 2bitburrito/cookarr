# syntax=docker/dockerfile:1
FROM node:22-alpine AS webbuild
WORKDIR /src/web
COPY web/package.json web/package-lock.json ./
RUN npm ci
COPY web/ ./
RUN npm run build

FROM golang:1.27-alpine AS gobuild
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
COPY --from=webbuild /src/web/dist ./web/dist
RUN CGO_ENABLED=0 go build -o /out/cookarr ./cmd/cookarr/

FROM alpine:3.20
RUN apk add --no-cache ca-certificates && \
    adduser -D -u 10001 cookarr
WORKDIR /app
COPY --from=gobuild /out/cookarr ./cookarr
RUN mkdir -p /app/data && chown -R cookarr:cookarr /app
USER cookarr
ENV ADDR=:1347
ENV DB_DRIVER=sqlite
ENV DB=/app/data/cookarr.db
EXPOSE 1347
ENTRYPOINT ["/app/cookarr"]
