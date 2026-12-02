FROM alpine:3.24.4

ARG TARGETOS
ARG TARGETARCH

WORKDIR /
COPY ./LICENSE .
COPY --chmod=755 ./scaleway-ddns-${TARGETOS}-${TARGETARCH}/scaleway-ddns-${TARGETOS}-${TARGETARCH} ./scaleway-ddns

USER nobody

ENTRYPOINT ["./scaleway-ddns", "run"]
