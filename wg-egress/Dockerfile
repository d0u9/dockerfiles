FROM alpine:3.24

LABEL org.opencontainers.image.title="WireGuard egress" \
      org.opencontainers.image.description="Minimal WireGuard peer that forwards its peers' traffic to the public internet only"

# The tunnel itself is the host kernel's WireGuard module; the image only
# carries the tools that configure it: wg, ip and nft.
RUN set -eux; \
    apk upgrade --no-cache; \
    apk add --no-cache iproute2-minimal nftables wireguard-tools-wg; \
    wg --version

COPY --chmod=0644 egress.nft /etc/wg-egress/egress.nft
COPY --chmod=0755 docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh

HEALTHCHECK --interval=60s --timeout=5s --start-period=60s --retries=3 \
    CMD /usr/local/bin/docker-entrypoint.sh healthcheck

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
