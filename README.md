# dockerfiles

Docker images, one directory each, every one built for `linux/amd64` and
`linux/arm64`. Each directory has its own README with usage details.

| Directory   | Image                       | Purpose                              |
|-------------|-----------------------------|--------------------------------------|
| `ai-digest` | `ai-digest`                 | Daily digest of RSS articles         |
| `caddy`     | `caddy-cloudflare`          | Caddy with Cloudflare DNS-01 support |
| `ops`       | `ops`                       | Emergency DigitalOcean SSH toolbox   |
| `samba`     | `samba`                     | Alpine-based Samba file server       |
| `wg-egress` | `wg-egress`                 | WireGuard peer as an internet exit   |

Images are published to Docker Hub as `d0u9/<image>` by each `buildx.sh`, and
to `ghcr.io/d0u9/<image>` by GitHub Actions; see
[.github/BUILDS.md](.github/BUILDS.md). Retired images live in `99-deprecated/`.
