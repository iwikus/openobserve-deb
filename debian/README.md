# Debian packaging

The package is assembled from the official OpenObserve OSS binary; this repository does not compile the upstream Rust project.

- `openobserve.service` — systemd unit installed in `/usr/lib/systemd/system`.
- `../scripts/download-upstream.sh` — downloads the versioned OSS archive.
- `../scripts/build-package.sh` — creates the architecture-specific binary package using `dpkg-deb`.

During first installation, Debconf asks for the initial root email and password. The password must be 8-128 characters and contain lowercase and uppercase letters, a digit, and one of @ % + !; only letters, digits and these symbols are accepted. If installation is non-interactive and no password is supplied, a random password is generated. The credentials are written to `/etc/openobserve/openobserve.env` with mode 0600. Existing configuration is not overwritten on upgrade.

The service is not enabled or started by package installation. The administrator can edit the environment file before starting it with `systemctl enable --now openobserve`.

The root credentials in the environment file are used only on first startup. Later changes can be made through OpenObserve's user management. To reset the root account to the values currently in `/etc/openobserve/openobserve.env` (for example, after a lockout), stop the service and run `sudo dpkg-reconfigure openobserve`. Select **Yes** at the reset prompt. The package runs the upstream `openobserve reset -c root` command with the current email, password, and data directory from the environment file. It refuses to reset while `openobserve.service` is running. The environment file is not modified and the password is not prompted again. Select **No** to leave the existing account unchanged.

The service runs as `openobserve:openobserve`. If `ZO_DATA_DIR` is changed to a custom path, the administrator must grant that account write access to the selected directory.

Supported architectures are amd64 and arm64. Only the standard non-SIMD upstream binaries are packaged. The package installs the Debian packaging history as `/usr/share/doc/openobserve/changelog.Debian.gz` and the matching official OSS release notes as `/usr/share/doc/openobserve/changelog.upstream`.
