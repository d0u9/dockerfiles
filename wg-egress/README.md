# WireGuard egress

A minimal WireGuard peer that lets its peers reach the public internet
through the container's network, and nothing else. A typical use is a
home exit for a remote server: the container dials out to the server, so the
home network needs no inbound port, and the server's traffic leaves through
the home connection.

The tunnel is the host kernel's WireGuard module. The image only holds the
tools that configure it (`wg`, `ip`, `nft`) on Alpine, and runs no daemon of
its own.

## Images

```
d0u9/wg-egress:latest                linux/amd64, linux/arm64, on Docker Hub
ghcr.io/d0u9/wg-egress:latest        the same, from GitHub Actions on master
ghcr.io/d0u9/wg-egress:<version>     the same, from a release tag
```

## What is forwarded

Traffic that arrives through the tunnel is forwarded only to public
addresses, and leaves masqueraded behind the container's address. Dropped:

- connections to the container itself;
- private, shared, link-local, loopback, multicast and reserved ranges
  (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`, `100.64.0.0/10`,
  `169.254.0.0/16`, `198.18.0.0/15`, `fc00::/7`, `fe80::/10` and others,
  see `egress.nft`).

The one exception is a port published with `WG_FORWARD` (below).

This keeps the tunnel's peers out of the networks the container is attached
to and of the host's LAN. It is the container's own policy: a host that must
not depend on it should apply the same restriction to the container's network
in its own firewall.

## Host requirements

- The `wireguard` kernel module, loaded on the host. The container cannot load
  modules:

  ```sh
  echo wireguard | sudo tee /etc/modules-load.d/wireguard.conf
  sudo modprobe wireguard
  ```

## Run

`/config/wg0.conf` is in `wg(8)` format, not `wg-quick` format: no `Address`,
`DNS` or `PostUp` lines.

```ini
[Interface]
PrivateKey = <this peer's private key>

[Peer]
PublicKey = <server public key>
Endpoint = vpn.example.com:51820
AllowedIPs = 10.0.0.1/32
PersistentKeepalive = 25
```

```sh
docker run -d --name wg-egress \
    --cap-add NET_ADMIN \
    --sysctl net.ipv4.ip_forward=1 \
    -e WG_ADDRESS=10.0.0.2/32 \
    -v ./wg0.conf:/config/wg0.conf:ro \
    ghcr.io/d0u9/wg-egress:latest
```

Each peer's `AllowedIPs` is routed into the tunnel; the default route stays on
the container's network. On the server, route the traffic to send home into
this peer.

| Variable | Default | Meaning |
| --- | --- | --- |
| `WG_ADDRESS` | required | Tunnel address(es), comma-separated, with prefix length. |
| `WG_CONFIG` | `/config/wg0.conf` | `wg(8)` configuration file. |
| `WG_FORWARD` | empty | Ports of the tunnel address sent on to a target, `protocol:port:address:port`, separated by spaces or commas. `tcp:22:172.16.0.1:22` lets the tunnel's peer reach the SSH server at `172.16.0.1` by dialling this container's tunnel address on port 22. The target may be private; nothing else private is reachable. |
| `WG_MTU` | `1420` | Interface MTU. |
| `WG_HANDSHAKE_MAX_AGE` | `180` | Health check fails when a peer's last handshake is older than this many seconds. Use `PersistentKeepalive` so idle tunnels still handshake. |

`--cap-add NET_ADMIN` applies to the container's own network namespace: it
lets the container create its interface and rules, not change the host's.

## Build

`./buildx.sh` builds both architectures and pushes `d0u9/wg-egress:latest` to
Docker Hub, after `docker login`. Pushing a tag `wg-egress/v<version>` builds
the same image in GitHub Actions and pushes it to ghcr.io as `<version>`; each
change to `wg-egress/` on `master` pushes ghcr.io `latest`.
