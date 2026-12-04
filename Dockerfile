FROM alpine:3.25.0 AS builder

ARG TARGETPLATFORM

WORKDIR /
COPY ./scaleway-ddns-linux-amd64/scaleway-ddns-linux-amd64 .
COPY ./scaleway-ddns-linux-arm64/scaleway-ddns-linux-arm64 .

RUN export BINARY_PLATFORM="$(echo $TARGETPLATFORM | sed "s#/#-#g")" && \
    mv "./scaleway-ddns-${BINARY_PLATFORM}" ./scaleway-ddns

FROM alpine:3.25.0

WORKDIR /
COPY ./LICENSE .
COPY --chmod=755 ./scaleway-ddns-${TARGETOS}-${TARGETARCH}/scaleway-ddns-${TARGETOS}-${TARGETARCH} ./scaleway-ddns

USER nobody

ENTRYPOINT ["./scaleway-ddns", "run"]
