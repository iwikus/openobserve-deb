# OpenObserve DEB

Unofficial Debian packages for [OpenObserve OSS](https://openobserve.ai/) on Debian and Ubuntu (**amd64** and **arm64**).

Packages use the official upstream Linux binaries.

## Install

Add the repository key:

```bash
sudo install -d -m 0755 /usr/share/keyrings
curl -fsSL https://iwikus.github.io/openobserve-deb/public.key |
  gpg --dearmor | sudo tee /usr/share/keyrings/openobserve-deb.gpg >/dev/null
```

Add the APT repository and install:

```bash
echo "deb [arch=amd64,arm64 signed-by=/usr/share/keyrings/openobserve-deb.gpg] https://iwikus.github.io/openobserve-deb stable main" |
  sudo tee /etc/apt/sources.list.d/openobserve.list
sudo apt update
sudo apt install openobserve
```

During installation, APT asks for the initial root email and password. The password must be 8-128 characters and contain lowercase and uppercase letters, a digit, and one of `@`, `%`, `+` or `!`. If installation runs non-interactively, a random password is generated instead.

The service is **not started automatically**. Before starting it, you can edit:

```bash
sudo nano /etc/openobserve/openobserve.env
```

Then start OpenObserve:

```bash
sudo systemctl enable --now openobserve
```

## Package details

- Binary: `/usr/bin/openobserve`
- systemd service: `openobserve.service`
- Environment file: `/etc/openobserve/openobserve.env` (root-only, mode 0600)
- Default data directory: `/var/lib/openobserve`
- Runs as the `openobserve` system user.
- Configuration and credentials are preserved during upgrades.
- To change the data directory, set `ZO_DATA_DIR` in the environment file and grant the `openobserve` user write access.

The web interface listens on port **5080** by default.

## Changing credentials

The `ZO_ROOT_USER_EMAIL` and `ZO_ROOT_USER_PASSWORD` values in the environment file are used to create the root account on the **first startup only**. Changing them later does not change the existing account.

After the first startup, change the account credentials in the OpenObserve UI under **IAM / Users**. Editing the environment file alone does not update the existing account.

If you need to synchronize the root account with the credentials currently stored in the environment file (for example, after a lockout), run:

```bash
sudo systemctl stop openobserve
sudo dpkg-reconfigure openobserve
```

Select **Yes** when asked to reset the root account. The package runs `openobserve reset -c root` using the current `ZO_ROOT_USER_EMAIL`, `ZO_ROOT_USER_PASSWORD`, and `ZO_DATA_DIR` values from `/etc/openobserve/openobserve.env`. It refuses to perform the reset while `openobserve.service` is running. Start the service again afterwards:

```bash
sudo systemctl start openobserve
```

The reconfiguration does not change the environment file or ask you to enter the password again. Select **No** to leave the existing root account unchanged.

## Releases and builds

Stable upstream releases are checked every Monday at 06:00 UTC. Packages are built for amd64 and arm64 and attached to GitHub Releases. Only final versions matching `MAJOR.MINOR.PATCH` are packaged.

To build manually, install `curl`, `jq`, `file`, `openssl`, `binutils`, and `dpkg-dev`, then run:

```bash
version=1.2.0
arch=amd64 # or arm64
mkdir -p "build/$arch" dist
bash scripts/download-upstream.sh "$version" "$arch"
revision=1 # increment this when repackaging the same upstream version
bash scripts/build-package.sh "$version" "$arch" "$revision"
```

The APT repository is hosted on GitHub Pages and signed with GPG. It retains the three newest upstream releases. To rebuild an existing release with packaging changes, run the build workflow manually with its Debian package revision set to 2 (or higher).

## Licensing

The packaging code and files in this repository are licensed under **GNU AGPL-3.0-only**; see [LICENSE](LICENSE).

OpenObserve is a separate upstream project. Its binaries, source code, trademarks, and applicable license terms remain subject to the upstream project's terms. This repository is unofficial and is not affiliated with or endorsed by OpenObserve, Inc.

## Links

- [OpenObserve website](https://openobserve.ai/)
- [Upstream repository](https://github.com/openobserve/openobserve)
- [Release documentation](https://openobserve.ai/docs/releases/)
