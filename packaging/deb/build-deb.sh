#!/bin/bash

# ===================================================
# Збірка DEB-пакета count-files у контейнері Ubuntu.
#
# Не потребує встановлення debhelper на хості.
#
# Використання:
#   ./packaging/deb/build-deb.sh
#
# Результат: dist/deb/*.deb
# ===================================================

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
DIST="$ROOT/dist/deb"
IMAGE="${IMAGE:-ubuntu:latest}"

mkdir -p "$DIST"

echo "==> Образ: $IMAGE"
echo "==> Джерела: $ROOT"
echo "==> Результат: $DIST"

docker run --rm \
    -v "$ROOT":/src:ro \
    -v "$DIST":/out \
    "$IMAGE" \
    bash -euo pipefail -c '
        export DEBIAN_FRONTEND=noninteractive
        apt-get update -qq
        apt-get install -y -qq build-essential debhelper devscripts >/dev/null

        mkdir -p /work/count-files-1.0
        cd /work
        cp /src/count_files.sh count-files-1.0/count_files
        mkdir -p count-files-1.0/packaging/man
        cp /src/packaging/man/count_files.1 count-files-1.0/packaging/man/
        mkdir -p count-files-1.0/packaging
        cp /src/packaging/count-files.conf count-files-1.0/packaging/
        cp -r /src/packaging/deb/debian count-files-1.0/debian

        cd count-files-1.0
        chmod +x debian/rules
        dpkg-buildpackage -us -uc -b

        echo "--- артефакти ---"
        ls -lh /work/*.deb
        cp /work/*.deb /out/
    '

echo "==> Готово:"
ls -lh "$DIST"/*.deb
