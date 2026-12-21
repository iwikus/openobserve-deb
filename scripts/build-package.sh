#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ne 2 ]]; then echo "Usage: $0 VERSION amd64|arm64" >&2; exit 2; fi
version="$1"; arch="$2"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Invalid stable version: $version" >&2; exit 2; }
[[ "$arch" == amd64 || "$arch" == arm64 ]] || { echo "Unsupported architecture: $arch" >&2; exit 2; }
root="build/package-$arch"
package="dist/openobserve_${version}-1_${arch}.deb"
rm -rf "$root"
mkdir -p "$root/DEBIAN" "$root/usr/bin" "$root/usr/lib/systemd/system" "$root/etc/openobserve"
install -m 0755 "build/$arch/openobserve" "$root/usr/bin/openobserve"
install -m 0644 debian/openobserve.service "$root/usr/lib/systemd/system/openobserve.service"
cat >"$root/DEBIAN/control" <<CONTROL
Package: openobserve
Version: ${version}-1
Section: admin
Priority: optional
Architecture: $arch
Depends: adduser, systemd, openssl
Maintainer: openobserve-deb maintainers
Homepage: https://openobserve.ai/
Description: OpenObserve observability platform (OSS)
 Unofficial Debian package of the OpenObserve OSS binary.
CONTROL
cat >"$root/DEBIAN/postinst" <<'POSTINST'
#!/bin/sh
set -e
case "$1" in
  configure)
    getent group openobserve >/dev/null || addgroup --system openobserve
    getent passwd openobserve >/dev/null || adduser --system --ingroup openobserve --no-create-home --home /var/lib/openobserve --shell /usr/sbin/nologin openobserve
    install -d -o openobserve -g openobserve -m 0750 /var/lib/openobserve
    install -d -o root -g root -m 0750 /etc/openobserve
    if [ ! -e /etc/openobserve/openobserve.env ]; then
      lower="$(tr -dc 'a-z' </dev/urandom | head -c 1)"
      upper="$(tr -dc 'A-Z' </dev/urandom | head -c 1)"
      digit="$(tr -dc '0-9' </dev/urandom | head -c 1)"
      special="$(tr -dc '@#%+=_' </dev/urandom | head -c 1)"
      rest="$(openssl rand -base64 48 | tr -dc 'A-Za-z0-9@#%+=_' | head -c 28)"
      password="$(printf '%s%s%s%s%s' "$lower" "$upper" "$digit" "$special" "$rest" | fold -w1 | shuf | tr -d '\n')"
      umask 077
      {
        printf '%s\n' 'ZO_DATA_DIR=/var/lib/openobserve'
        printf '%s\n' 'ZO_ROOT_USER_EMAIL=root@localhost'
        printf 'ZO_ROOT_USER_PASSWORD=%s\n' "$password"
      } >/etc/openobserve/openobserve.env
      chmod 0600 /etc/openobserve/openobserve.env
    fi
    chown root:root /etc/openobserve/openobserve.env
    chmod 0600 /etc/openobserve/openobserve.env
    systemctl daemon-reload || true
    systemctl enable openobserve.service >/dev/null 2>&1 || true
    systemctl restart openobserve.service >/dev/null 2>&1 || systemctl start openobserve.service >/dev/null 2>&1 || true
    ;;
esac
exit 0
POSTINST
chmod 0755 "$root/DEBIAN/postinst"
cat >"$root/DEBIAN/prerm" <<'PRERM'
#!/bin/sh
set -e
if [ "$1" = remove ] || [ "$1" = deconfigure ]; then
  if command -v systemctl >/dev/null 2>&1; then
    systemctl stop openobserve.service >/dev/null 2>&1 || true
    systemctl disable openobserve.service >/dev/null 2>&1 || true
  fi
fi
exit 0
PRERM
chmod 0755 "$root/DEBIAN/prerm"
cat >"$root/DEBIAN/postrm" <<'POSTRM'
#!/bin/sh
set -e
if [ "$1" = remove ] || [ "$1" = purge ]; then
  systemctl daemon-reload >/dev/null 2>&1 || true
fi
exit 0
POSTRM
chmod 0755 "$root/DEBIAN/postrm"
mkdir -p dist
dpkg-deb --root-owner-group --build "$root" "$package"
dpkg-deb --info "$package"
