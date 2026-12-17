FROM debian:trixie-slim AS download

ARG ACTIVITYWATCH_VERSION=v0.14.3
ARG TARGETARCH

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl unzip \
    && rm -rf /var/lib/apt/lists/*

RUN set -eu; \
    test "${TARGETARCH}" = "amd64" || { echo "Only linux/amd64 is supported" >&2; exit 1; }; \
    case "${ACTIVITYWATCH_VERSION}" in \
      v[0-9]*) ;; \
      *) echo "Use a release tag such as v0.14.3" >&2; exit 1 ;; \
    esac; \
    case "${ACTIVITYWATCH_VERSION}" in \
      *[!a-zA-Z0-9._-]*) echo "Invalid release tag" >&2; exit 1 ;; \
    esac; \
    curl -fsSL --retry 3 \
      "https://github.com/ActivityWatch/activitywatch/releases/download/${ACTIVITYWATCH_VERSION}/activitywatch-${ACTIVITYWATCH_VERSION}-linux-x86_64.zip" \
      -o /tmp/activitywatch.zip; \
    unzip -q /tmp/activitywatch.zip 'activitywatch/aw-server/*' -d /opt; \
    test -f /opt/activitywatch/aw-server/aw-server; \
    chmod +x /opt/activitywatch/aw-server/aw-server

FROM debian:trixie-slim

RUN useradd --create-home --uid 10001 activitywatch \
    && mkdir -p /home/activitywatch/.local/share \
    && chown -R activitywatch:activitywatch /home/activitywatch

COPY --from=download /opt/activitywatch/aw-server /opt/activitywatch/aw-server

ENV HOME=/home/activitywatch
USER activitywatch
WORKDIR /home/activitywatch
EXPOSE 5600
ENTRYPOINT ["/opt/activitywatch/aw-server/aw-server"]
CMD ["--host", "0.0.0.0"]
