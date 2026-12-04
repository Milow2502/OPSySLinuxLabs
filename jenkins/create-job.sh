#!/bin/bash

# ===================================================
# Створення (або оновлення) Jenkins-job з Jenkinsfile
# та опціональний запуск збірки.
#
# Використання:
#   ./jenkins/create-job.sh            # створити/оновити job
#   ./jenkins/create-job.sh --build    # + запустити збірку
#
# Змінні середовища:
#   JOB_NAME             — ім'я job (типово: OPSySLinuxLabs)
#   JENKINS_URL_OVERRIDE — якщо Jenkins не на 127.0.0.1:18080
# ===================================================

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$HERE/.."
ROOT="$(pwd)"

BUILD=0
[ "${1:-}" = "--build" ] && BUILD=1

JOB="${JOB_NAME:-OPSySLinuxLabs}"
URL="${JENKINS_URL_OVERRIDE:-http://127.0.0.1:18080}"
ADMIN_ID="$(grep '^JENKINS_ADMIN_ID=' .env | cut -d= -f2)"
ADMIN_PASS="$(grep '^JENKINS_ADMIN_PASSWORD=' .env | cut -d= -f2)"

CJ="$(mktemp)"
trap 'rm -f "$CJ"' EXIT

# CSRF-крамб діє в межах сесії, тому тримаємо cookie jar
CRUMB="$(curl -s -c "$CJ" -u "${ADMIN_ID}:${ADMIN_PASS}" \
         "${URL}/crumbIssuer/api/json" \
         | grep -oP '(?<="crumb":")[^"]+')"

if [ -z "$CRUMB" ]; then
    echo "!! Не вдалося отримати CSRF-крамб" >&2
    exit 1
fi

post() {  # post <url> [--data-binary file]
    curl -s -b "$CJ" -c "$CJ" -u "${ADMIN_ID}:${ADMIN_PASS}" \
         -H "Jenkins-Crumb: ${CRUMB}" "$@"
}

CONFIG="$ROOT/jenkins/job/config.xml"

if curl -s -b "$CJ" -c "$CJ" -u "${ADMIN_ID}:${ADMIN_PASS}" \
        -o /dev/null -f "${URL}/job/${JOB}/api/json"; then
    echo "==> Оновлення job '${JOB}'"
    post -X POST -H "Content-Type: application/xml" \
         --data-binary "@${CONFIG}" "${URL}/job/${JOB}/config.xml"
else
    echo "==> Створення job '${JOB}'"
    post -X POST -H "Content-Type: application/xml" \
         --data-binary "@${CONFIG}" "${URL}/createItem?name=${JOB}"
fi

echo "==> Job: ${URL}/job/${JOB}/"

if [ "$BUILD" -eq 1 ]; then
    echo "==> Запуск збірки..."
    post -X POST "${URL}/job/${JOB}/build"
    sleep 5
    post "${URL}/job/${JOB}/lastBuild/api/json?tree=number,url,result,building" \
        | head -c 400
    echo
fi
