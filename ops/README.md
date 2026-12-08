# ops

Emergency DigitalOcean toolbox reached over SSH. It holds `doctl` and the
`ops-*` commands (`ops-new-ip`, `ops-move-ip`, `ops-dns`, ...) and no
credentials: the DigitalOcean token stays encrypted in a vault volume and is
unlocked per session with `ops-unlock`. [OPBOOK.md](OPBOOK.md) lists the
commands by situation and is also shown inside the container.

## Images

```
d0u9/ops:latest                linux/amd64, linux/arm64, on Docker Hub
ghcr.io/d0u9/ops:latest        the same, from GitHub Actions on master
ghcr.io/d0u9/ops:<version>     the same, from a release tag
```

`./buildx.sh` builds both architectures and pushes `d0u9/ops:latest` to Docker
Hub, after `docker login`.

## Run

Mount at run time:

- `/etc/ops/ca.pub`: the SSH user CA public key that signs login certificates.
- `/etc/ops/emails`: allowed emails, one per line. Each gets a login name, the
  part before the `@`.
- `/var/lib/ops/ssh`: volume for the SSH host key.
- `/var/lib/ops/vault`: the encrypted credentials.

The root filesystem can be read-only. Port 22 is exposed.
