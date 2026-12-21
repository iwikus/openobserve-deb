# OpenObserve DEB

Unofficial Debian package for [OpenObserve](https://openobserve.ai/), intended for Debian and Ubuntu systems.

The goal of this project is to provide a straightforward, maintainable way to install and manage OpenObserve OSS using a native `.deb` package and systemd.

> **Status: Work in progress.** Packaging, supported distribution releases, architectures and installation instructions are not finalized yet. Do not use this repository as a production installation source.

## Project goals

- Build native `.deb` packages for Debian and Ubuntu.
- Install OpenObserve as a systemd-managed service.
- Keep configuration in `/etc/openobserve/openobserve.env`.
- Run the service under a dedicated, unprivileged `openobserve` system user.
- Allow the data directory to be configured through `ZO_DATA_DIR`.
- Preserve local configuration and generated credentials across package upgrades.
- Provide reproducible package builds and, eventually, an APT repository.

## Planned package layout

The package is expected to use the following filesystem locations:

| Path | Purpose |
| --- | --- |
| `/usr/bin/openobserve` | OpenObserve executable |
| `/etc/openobserve/openobserve.env` | Service configuration |
| `/var/lib/openobserve/` | Default data directory |
| `/usr/lib/systemd/system/openobserve.service` | systemd service unit |

The data directory will be configurable; `/var/lib/openobserve` is only the planned default.

## Building

Build instructions will be added when the packaging implementation is in place.

## Licensing

The original packaging code and files in this repository are licensed under **GNU AGPL-3.0-only**. See [LICENSE](LICENSE).

OpenObserve is a separate upstream project. Its source code, binary releases, trademarks and license remain subject to the upstream terms and notices. This project is unofficial and is not affiliated with, endorsed by, or sponsored by OpenObserve, Inc.

When distributing an OpenObserve binary in a package, the corresponding source and other applicable license obligations must be handled for the exact upstream version being packaged.

## Links

- [OpenObserve website](https://openobserve.ai/)
- [OpenObserve upstream repository](https://github.com/openobserve/openobserve)
