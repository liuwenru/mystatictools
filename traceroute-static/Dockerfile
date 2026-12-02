ARG ALPINE_VERSION=3.22
FROM alpine:${ALPINE_VERSION} AS builder
ARG TRACEROUTE_VERSION=2.1.6
ARG TRACEROUTE_SHA256=9ccef9cdb9d7a98ff7fbf93f79ebd0e48881664b525c4b232a0fcec7dcb9db5e
ARG TARGETARCH

# linux-headers 提供 Linux 错误队列接口；Python 仅用于测试。
RUN apk add --no-cache build-base linux-headers python3
WORKDIR /build/traceroute
COPY sources/traceroute-${TRACEROUTE_VERSION}.tar.gz /tmp/traceroute.tar.gz
RUN printf '%s  %s\n' "${TRACEROUTE_SHA256}" /tmp/traceroute.tar.gz | sha256sum -c - \
    && tar -xzf /tmp/traceroute.tar.gz --strip-components=1 \
    && make -j4 traceroute LDFLAGS='-static -s' \
    && mkdir -p /out \
    && cp traceroute/traceroute traceroute/traceroute.8 COPYING COPYING.LIB /out/

RUN readelf -h /out/traceroute > /tmp/elf-header \
    && case "${TARGETARCH}" in \
        amd64) grep 'Machine:.*X86-64' /tmp/elf-header ;; \
        arm64) grep 'Machine:.*AArch64' /tmp/elf-header ;; \
        *) exit 1 ;; \
    esac \
    && readelf -l /out/traceroute > /tmp/elf-program \
    && ! grep -q 'INTERP' /tmp/elf-program \
    && readelf -d /out/traceroute > /tmp/elf-dynamic \
    && ! grep -q '(NEEDED)' /tmp/elf-dynamic

COPY test/smoke.py /build/smoke.py
# 测试只用独立网络命名空间的回环；chroot 内仅放二进制。
RUN --network=none python3 /build/smoke.py /out/traceroute "${TRACEROUTE_VERSION}" \
    && cd /out \
    && sha256sum traceroute traceroute.8 COPYING COPYING.LIB > SHA256SUMS

FROM scratch AS artifact
COPY --from=builder /out/ /
