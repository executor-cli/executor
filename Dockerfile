# syntax=docker/dockerfile:1.4
# ================================
# Build image
# ================================
ARG BUILDER_IMAGE=swift:6.1
ARG RUNTIME_IMAGE=swift:6.1-slim

# Builder image
FROM ${BUILDER_IMAGE} AS build

WORKDIR /build

COPY . /build

# Compile with optimizations
ARG SWIFT_FLAGS="-c release -Xswiftc -g -Xswiftc -static-stdlib"

# Build the executor binary
RUN swift build --package-path /build $SWIFT_FLAGS --product executor

# Copy the executor binary and resource bundles (mutualized BIN_PATH)
RUN BIN_PATH=$(swift build $SWIFT_FLAGS --show-bin-path) && \
    mkdir -p /executor-binary && \
    cp $BIN_PATH/executor /executor-binary/executor && \
    chmod +x /executor-binary/executor

RUN BIN_PATH=$(swift build $SWIFT_FLAGS --show-bin-path) && \
    mkdir -p /executor-resources && \
    find $BIN_PATH -name "executor_*.resources" -exec cp -r {} /executor-resources/ \;

# Copy Swift toolchain libraries (copy all Swift libs to ensure dependencies are met)
RUN mkdir -p /executor-libs && \
    cp /usr/lib/libsourcekitdInProc.so /executor-libs/ && \
    cp -r /usr/lib/swift/linux/*.so /executor-libs/ && \
    cp -r /usr/lib/swift/host/compiler/*.so /executor-libs/ 2>/dev/null || true

# Clean up build artifacts to reduce layer size
RUN rm -rf /build/.build/*/ModuleCache \
           /build/.build/*/index \
           /root/.cache

# ================================
# Run image
# ================================

FROM ${RUNTIME_IMAGE}

# Copy the executable, resource bundles, and shared libraries
COPY --from=build /executor-binary/executor /usr/bin/executor
COPY --from=build /executor-resources /usr/bin/
COPY --from=build /executor-libs/* /usr/lib/

# Install git CLI needed by git-based commands
RUN apt-get update && \
    apt-get install -y git && \
    rm -rf /var/lib/apt/lists/*

# Set entrypoint
CMD ["executor"]
