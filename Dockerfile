FROM debian:bookworm-slim@sha256:56ff6d36d4eb3db13a741b342ec466f121480b5edded42e4b7ee850ce7a418ee

ARG DEBIAN_RELEASE=bookworm
ARG DEBIAN_SNAPSHOT=20260306T000000Z

RUN rm -f /etc/apt/sources.list.d/debian.sources \
    && printf 'deb [check-valid-until=no] http://snapshot.debian.org/archive/debian/%s/ %s main\n' "$DEBIAN_SNAPSHOT" "$DEBIAN_RELEASE" > /etc/apt/sources.list \
    && printf 'Acquire::Check-Valid-Until "false";\n' > /etc/apt/apt.conf.d/99snapshot \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        ca-certificates \
        clang \
        lld \
        cmake \
        ninja-build \
        wasi-libc \
        libclang-rt-dev-wasm32 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
ENV TZ=UTC LANG=C LC_ALL=C
COPY . /src
CMD ["./scripts/build-wasi.sh"]
