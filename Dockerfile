# syntax=docker/dockerfile:1.4
# ================================
# Build image
# ================================
ARG BUILDER_IMAGE=swift:6.4.2-noble
# executor links the Swift stdlib statically, so a plain Ubuntu matching the builder's base is enough.
ARG RUNTIME_IMAGE=ubuntu:24.04

FROM ${BUILDER_IMAGE} AS build

WORKDIR /build

COPY . /build

# -lcurl: FoundationNetworking's static library needs libcurl at link time
ARG SWIFT_FLAGS="-c release -Xswiftc -static-stdlib -Xlinker -lcurl"

# .build and SwiftPM's cache stay in cache mounts so they never become image layers.
# HTTP/1.1 avoids HTTP/2 stream cancels on flaky networks; the retries absorb transient clone failures.
RUN --mount=type=cache,target=/build/.build \
    --mount=type=cache,target=/root/.cache \
    git config --global http.version HTTP/1.1 && \
    for attempt in 1 2 3 4 5; do \
        swift package --package-path /build resolve && break; \
        [ "$attempt" = 5 ] && exit 1; \
        sleep 5; \
    done && \
    swift build --package-path /build $SWIFT_FLAGS --product executor && \
    BIN_PATH=$(swift build --package-path /build $SWIFT_FLAGS --show-bin-path) && \
    mkdir -p /runtime/usr/bin && \
    install -m 0755 "$BIN_PATH/executor" /runtime/usr/bin/executor && \
    find "$BIN_PATH" -maxdepth 1 -name "*.resources" -exec cp -r {} /runtime/usr/bin/ \; && \
    strip /runtime/usr/bin/executor

# ================================
# Run image
# ================================
FROM ${RUNTIME_IMAGE}

# libcurl/libxml2: Foundation (linked statically) still loads them dynamically.
# git: git-based commands shell out to it.
RUN export DEBIAN_FRONTEND=noninteractive && \
    apt-get update && \
    apt-get install -y --no-install-recommends libcurl4t64 libxml2 ca-certificates tzdata git && \
    rm -rf /var/lib/apt/lists/*

# CI checkouts are owned by another uid than the container user.
RUN git config --system --add safe.directory '*'

COPY --from=build /runtime/ /

CMD ["executor"]
