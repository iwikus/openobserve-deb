#!/usr/bin/env bash
set -euo pipefail
if [[ $# -lt 2 || $# -gt 3 ]]; then echo "Usage: $0 VERSION amd64|arm64 [DEBIAN_REVISION]" >&2; exit 2; fi
version="$1"; arch="$2"; revision="${3:-1}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Invalid stable version: $version" >&2; exit 2; }
[[ "$arch" == amd64 || "$arch" == arm64 ]] || { echo "Unsupported architecture: $arch" >&2; exit 2; }
[[ "$revision" =~ ^[1-9][0-9]*$ ]] || { echo "Invalid Debian revision: $revision" >&2; exit 2; }
root="build/package-$arch"
package="dist/openobserve_${version}-${revision}_${arch}.deb"
rm -rf "$root"
mkdir -p "$root/DEBIAN" "$root/usr/bin" "$root/usr/lib/systemd/system" "$root/etc/openobserve"
install -m 0755 "build/$arch/openobserve" "$root/usr/bin/openobserve"
install -m 0644 debian/openobserve.service "$root/usr/lib/systemd/system/openobserve.service"
cat >"$root/DEBIAN/control" <<CONTROL
Package: openobserve
Version: ${version}-${revision}
Section: admin
Priority: optional
Architecture: $arch
Pre-Depends: debconf | debconf-2.0
Depends: adduser, systemd, openssl
Maintainer: openobserve-deb maintainers
Homepage: https://openobserve.ai/
Description: OpenObserve observability platform (OSS)
 Unofficial Debian package of the OpenObserve OSS binary.
CONTROL
cat >"$root/DEBIAN/templates" <<'TEMPLATES'
Template: openobserve/root_email
Type: string
Default: root@localhost
Description: OpenObserve root user email:
 Enter the email address for the initial OpenObserve root account.

Template: openobserve/root_password
Type: password
Description: OpenObserve root user password:
 Enter a password for the initial root account (8-128 characters,
 including lowercase, uppercase, a digit and one of @ % + !).

Template: openobserve/password_invalid
Type: error
Description: Invalid OpenObserve root password
Use 8-128 characters with lowercase and uppercase letters, a digit,
and at least one of @ % + !. Use only letters, digits and these symbols.
TEMPLATES
cat >"$root/DEBIAN/config" <<'CONFIG'
#!/bin/sh
set -e
. /usr/share/debconf/confmodule
if [ "$1" = configure ] && [ ! -e /etc/openobserve/openobserve.env ]; then
  db_input high openobserve/root_email || true
  db_go || true
  while :; do
    db_input high openobserve/root_password || true
    db_go || true
    db_get openobserve/root_password
    password="$RET"
    if [ -z "$password" ]; then
      break
    fi
    length=${#password}
    if [ "$length" -ge 8 ] && [ "$length" -le 128 ] &&
       printf '%s' "$password" | grep -q '[a-z]' &&
       printf '%s' "$password" | grep -q '[A-Z]' &&
       printf '%s' "$password" | grep -q '[0-9]' &&
       printf '%s' "$password" | grep -q '[@%+!]' &&
       ! printf '%s' "$password" | grep -q '[^A-Za-z0-9@%+!]'; then
      break
    fi
    db_fset openobserve/root_password seen false
    db_input high openobserve/password_invalid || true
    db_go || true
  done
fi
exit 0
CONFIG
chmod 0755 "$root/DEBIAN/config"
cat >"$root/DEBIAN/postinst" <<'POSTINST'
#!/bin/sh
set -e
case "$1" in
  configure)
    . /usr/share/debconf/confmodule
    getent group openobserve >/dev/null || addgroup --system openobserve
    getent passwd openobserve >/dev/null || adduser --system --ingroup openobserve --no-create-home --home /var/lib/openobserve --shell /usr/sbin/nologin openobserve
    install -d -o openobserve -g openobserve -m 0750 /var/lib/openobserve
    install -d -o root -g root -m 0750 /etc/openobserve
    if [ ! -e /etc/openobserve/openobserve.env ]; then
      db_get openobserve/root_email
      root_email="$RET"
      db_get openobserve/root_password
      password="$RET"
      if [ -z "$password" ]; then
        lower="$(tr -dc 'a-z' </dev/urandom | head -c 1)"
        upper="$(tr -dc 'A-Z' </dev/urandom | head -c 1)"
        digit="$(tr -dc '0-9' </dev/urandom | head -c 1)"
        special="$(tr -dc '@%+!' </dev/urandom | head -c 1)"
        rest="$(openssl rand -base64 48 | tr -dc 'A-Za-z0-9@%+!' | head -c 28)"
        password="$(printf '%s%s%s%s%s' "$lower" "$upper" "$digit" "$special" "$rest" | fold -w1 | shuf | tr -d '\n')"
        echo "OpenObserve generated an initial password. Read it from /etc/openobserve/openobserve.env."
      fi
      umask 077
      {
        printf '%s\n' 'ZO_DATA_DIR=/var/lib/openobserve'
        printf 'ZO_ROOT_USER_EMAIL=%s\n' "$root_email"
        printf 'ZO_ROOT_USER_PASSWORD=%s\n' "$password"
      } >/etc/openobserve/openobserve.env
      chmod 0600 /etc/openobserve/openobserve.env
      db_purge
    fi
    chown root:root /etc/openobserve/openobserve.env
    chmod 0600 /etc/openobserve/openobserve.env
    systemctl daemon-reload || true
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
