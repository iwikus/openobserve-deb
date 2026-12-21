# OpenObserve DEB

Unofficial Debian packages for [OpenObserve OSS](https://openobserve.ai/), targeting Debian and Ubuntu on **amd64** and **arm64**. The packages use the regular non-SIMD upstream binaries.

> **Status: early implementation / not production-ready.** The packaging scripts and weekly release workflow are in place, but the upstream-published SHA256 values must be configured and the packages still need installation/runtime testing on supported Debian and Ubuntu releases. APT publication is not enabled yet.

## Current implementation

- A weekly upstream check runs every Monday at 06:00 UTC.
- Only final version tags matching vMAJOR.MINOR.PATCH are accepted. Drafts, prereleases, rc, alpha, beta, and other suffixed versions are excluded.
- Builds target amd64 and arm64 using the official OpenObserve OSS binary download endpoint; no SIMD variant is selected.
- Each downloaded archive must match the SHA256 value supplied through GitHub Actions repository variables. A missing checksum or mismatch stops the build.
- Successful builds are attached to a GitHub Release named openobserve-vVERSION.

### Required repository variables

Before the first build, add these under **Settings → Secrets and variables → Actions → Variables**:

| Variable | Value |
| --- | --- |
| OPENOBSERVE_SHA256_AMD64 | SHA256 published by OpenObserve for the matching OSS amd64 archive |
| OPENOBSERVE_SHA256_ARM64 | SHA256 published by OpenObserve for the matching OSS arm64 archive |

These values must come from the upstream publisher for the exact version being built. Do not calculate a checksum locally and treat it as an upstream authenticity check. The workflow deliberately fails closed until both values are provided. When upstream changes version, update both variables before the scheduled build.

## Package behavior

- Binary: /usr/bin/openobserve
- Service: openobserve.service
- Environment: /etc/openobserve/openobserve.env
- Default data directory: /var/lib/openobserve
- Service account: system user and group openobserve
- Configuration and generated root credentials are preserved during upgrades.
- The initial password is generated during first package configuration and stored in the root-only environment file. Read it with sudo cat /etc/openobserve/openobserve.env.
- To use another data directory, set ZO_DATA_DIR in the environment file and ensure the openobserve user can write to it.

The systemd unit intentionally does not use ProtectSystem=strict, StateDirectory=, or a fixed WorkingDirectory=, so an administrator can select a data path outside /var/lib/openobserve.

## Manual build

The workflow can be started from **Actions → Build OpenObserve DEB → Run workflow**. Leave the version empty to detect the latest stable upstream release, or enter a final version such as 1.2.0.

For a local build, install curl, jq, file, openssl, binutils, and dpkg-dev, export the upstream checksums, then run:

\`\`\`bash
export OPENOBSERVE_SHA256_AMD64='...'
export OPENOBSERVE_SHA256_ARM64='...'

version=1.2.0
arch=amd64 # or arm64
mkdir -p "build/$arch" dist
bash scripts/download-upstream.sh "$version" "$arch"
bash scripts/build-package.sh "$version" "$arch"
\`\`\`

The archive URL follows the official upstream downloadO2.sh implementation for the opensource edition. The package builder itself does not compile OpenObserve.

## APT repository

The signed APT repository is published to GitHub Pages after a successful package release. Before enabling it:

1. In **Settings → Pages**, set the source to **GitHub Actions**.
2. Create a dedicated repository-signing key on a secure workstation (RSA 4096 is a conservative compatibility choice).
3. Add the armored private key as Actions secret APT_GPG_PRIVATE_KEY and its passphrase as APT_GPG_PASSPHRASE.
4. Run **Actions → Publish APT repository** once, or let it run after the next successful package build.

The workflow retains the three newest packaged versions in the repository and signs Release metadata. The public key is published as public.key.

After Pages is deployed, install the repository key and source:

```bash
sudo install -d -m 0755 /usr/share/keyrings
curl -fsSL https://iwikus.github.io/openobserve-deb/public.key |
  gpg --dearmor | sudo tee /usr/share/keyrings/openobserve-deb.gpg >/dev/null
echo "deb [arch=amd64,arm64 signed-by=/usr/share/keyrings/openobserve-deb.gpg] https://iwikus.github.io/openobserve-deb stable main" |
  sudo tee /etc/apt/sources.list.d/openobserve.list
sudo apt update
sudo apt install openobserve
```

Do not add this source until the first Pages deployment has completed and the public key URL is available.

## Licensing and relationship to upstream

The packaging code and files in this repository are licensed under **GNU AGPL-3.0-only**. See LICENSE.

OpenObserve is a separate upstream project. Its source code, binary releases, trademarks and license remain subject to upstream terms and notices. This project is unofficial and is not affiliated with, endorsed by, or sponsored by OpenObserve, Inc. Applicable source-code and other license obligations for each distributed upstream binary must be reviewed and fulfilled.

## Links

- [OpenObserve website](https://openobserve.ai/)
- [OpenObserve upstream repository](https://github.com/openobserve/openobserve)
- [OpenObserve release documentation](https://openobserve.ai/docs/releases/)
