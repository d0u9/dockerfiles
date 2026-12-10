# Automated image builds

Each active image has a small workflow in `.github/workflows/` that calls the
shared `image.yaml`. Retired images under `99-deprecated/` are not built.

- Push changes to an image directory on `master` to build and publish its
  `latest` tag to GHCR. Changes to its workflow or to `image.yaml` also
  trigger a build.
- To rebuild manually, open **Actions**, select the image workflow, choose
  **Run workflow**, and select `master`. Manual runs on other refs are skipped.
- A newer `master` build cancels the previous build of the same image.
  Version-tag builds have separate concurrency groups and are not canceled.
- Push `<directory>/v<version>` to publish a version tag. For example,
  `samba/v1.2.3` publishes `ghcr.io/d0u9/samba:1.2.3`. Version releases do not
  overwrite `latest`.
- Every image carries the `org.opencontainers.image.revision` label with the
  commit it was built from, so a `latest` image can be traced to its commit.

Images are `ai-digest`, `caddy-cloudflare` (directory `caddy`), `ops`, `samba`,
and `wg-egress`. Every build publishes one manifest for `linux/amd64` and `linux/arm64`.
The ai-digest runtime version is the release version for tags and the short
commit SHA for branch builds.

To add an image, copy one of the small workflows and change its directory,
image name and options.

Publishing uses the workflow's `GITHUB_TOKEN` with `packages: write`; no
Docker Hub token is needed. Enable GitHub Actions in the repository settings.
To allow anonymous pulls, set the published GHCR package visibility to public.
Local `buildx.sh` scripts retain their existing Docker Hub publishing behavior.
