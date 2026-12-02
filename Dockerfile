FROM debian:bookworm-slim AS admin
ARG FLUTTER_REVISION=ae9b586f34a8443573f82ef57c3bf914a908cbf7
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl git unzip xz-utils && rm -rf /var/lib/apt/lists/*
RUN git init /opt/flutter && git -C /opt/flutter remote add origin https://github.com/flutter/flutter.git && \
    git -C /opt/flutter fetch --depth 1 origin "$FLUTTER_REVISION" && git -C /opt/flutter checkout FETCH_HEAD
ENV PATH="/opt/flutter/bin:$PATH"
WORKDIR /src
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get --enforce-lockfile
COPY lib/ lib/
COPY assets/ assets/
COPY font/ font/
COPY web/*.html web/*.js web/*.json web/*.png web/
COPY web/icons/ web/icons/
RUN flutter build web --no-pub --no-wasm-dry-run --target lib/admin_main.dart --base-href /admin/ \
    --dart-define=GO_API_BASE_URL=/api/v1/game

FROM node:24-bookworm-slim AS landing
WORKDIR /src
COPY web/landing/ ./
RUN npx --yes --package typescript@5.9.3 tsc main.ts --strict --target ES2022 --module ES2022 --outDir public

FROM golang:1.26-bookworm AS backend
WORKDIR /src
COPY backend/go/go.mod backend/go/go.sum ./
RUN go mod download
COPY backend/go/ ./
RUN CGO_ENABLED=0 go build -trimpath -o /out/sbersmile .

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=backend /out/sbersmile ./sbersmile
COPY --from=admin /src/build/web/ ./public/admin/
COPY --from=landing /src/public/ ./public/landing/
ENV PORT=8080
EXPOSE 8080
USER 65534:65534
ENTRYPOINT ["/app/sbersmile"]
