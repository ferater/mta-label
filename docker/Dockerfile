# Stage 1: Build pure-Dart self-hosted server bundle (with sqlite3 native assets)
FROM dart:stable AS server-builder
WORKDIR /workspace
COPY pubspec.yaml pubspec.lock analysis_options.yaml ./
COPY packages ./packages
COPY apps/print_server ./apps/print_server
# Keep apps/studio_app pubspec only so workspace resolution succeeds
COPY apps/studio_app/pubspec.yaml ./apps/studio_app/pubspec.yaml

RUN dart pub get --offline || dart pub get
WORKDIR /workspace/apps/print_server
RUN dart build cli -t bin/server.dart -o /out/server_bundle

# Stage 2: Minimal runtime (~55 MB) with DejaVuSans Turkish Unicode TTF + glibc
FROM debian:bookworm-slim
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates fonts-dejavu-core libsqlite3-0 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY --from=server-builder /out/server_bundle /app/server_bundle
# Optional: mount or copy Flutter Web build (--no-web-resources-cdn --pwa-strategy=none) into /app/web_dist
ENV HOST=0.0.0.0
ENV PORT=8080
ENV DB_PATH=/app/data/mta_label.db
ENV WEB_DIR=/app/web_dist
ENV FONT_PATH=/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf

EXPOSE 8080
VOLUME ["/app/data"]

ENTRYPOINT ["/app/server_bundle/bin/server"]
