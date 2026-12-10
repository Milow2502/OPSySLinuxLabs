#!/bin/bash

# ===================================================
# Збірка RPM-пакета count-files у контейнері Fedora.
#
# Не потребує встановлення rpm-build на хості —
# усі залежності живуть усередині образу.
#
# Використання:
#   ./packaging/rpm/build-rpm.sh
#
# Результат: dist/rpm/*.rpm
# ===================================================

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
DIST="$ROOT/dist/rpm"
IMAGE="${IMAGE:-fedora:latest}"

mkdir -p "$DIST"

echo "==> Образ: $IMAGE"
echo "==> Джерела: $ROOT"
echo "==> Результат: $DIST"

docker run --rm \
    -v "$ROOT":/src:ro \
    -v "$DIST":/out \
    "$IMAGE" \
    bash -euo pipefail -c '
        dnf install -y -q rpm-build rpmdevtools >/dev/null
        rpmdev-setuptree

        mkdir -p ~/rpmbuild/SOURCES/count-files-1.0
        cp /src/count_files.sh \
           /src/packaging/count-files.conf \
           /src/packaging/man/count_files.1 \
           ~/rpmbuild/SOURCES/count-files-1.0/

        cd ~/rpmbuild/SOURCES
        tar czf count-files-1.0.tar.gz count-files-1.0

        cp /src/packaging/rpm/count-files.spec ~/rpmbuild/SPECS/
        rpmbuild -ba ~/rpmbuild/SPECS/count-files.spec

        echo "--- артефакти ---"
        find ~/rpmbuild/RPMS -name "*.rpm" -exec ls -lh {} \;
        cp ~/rpmbuild/RPMS/noarch/*.rpm /out/
    '

echo "==> Готово:"
ls -lh "$DIST"/*.rpm
