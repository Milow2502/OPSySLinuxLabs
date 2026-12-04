#!/bin/bash

# ===================================================
# Створення (або оновлення) Jenkins-job з Jenkinsfile.
#
# Використання:
#   ./jenkins/create-job.sh
#
# Змінні середовища:
#   JOB_NAME  — ім'я job (типово: OPSySLinuxLabs)
#   JENKINS_URL_OVERRIDE — якщо Jenkins не на 127.0.0.1:18080
# ===================================================

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$HERE/.."
ROOT="$(pwd)"

JOB="${JOB_NAME:-OPSySLinuxLabs}"
URL="${JENKINS_URL_OVERRIDE:-http://127.0.0.1:18080}"
ADMIN_ID="$(grep '^JENKINS_ADMIN_ID=' .env | cut -d= -f2)"
ADMIN_PASS="$(grep '^JENKINS_ADMIN_PASSWORD=' .env | cut -d= -f2)"

# CSRF-крамб (Jenkins вимагає його для POST)
CRUMB_JSON="$(curl -s -u "${ADMIN_ID}:${ADMIN_PASS}" "${URL}/crumbIssuer/api/json" || true)"
CRUMB_FIELD="$(echo "$CRUMB_JSON" | grep -oP '(?<="crumbRequestField":")[^"]+' || true)"
CRUMB_VALUE="$(echo "$CRUMB_JSON" | grep -oP '(?<="crumb":")[^"]+' || true)"

CURL=(curl -s -u "${ADMIN_ID}:${ADMIN_PASS}")
if [ -n "$CRUMB_FIELD" ]; then
    CURL+=(-H "${CRUMB_FIELD}: ${CRUMB_VALUE}")
fi

CONFIG="$ROOT/jenkins/job/config.xml"

if "${CURL[@]}" -o /dev/null -f "${URL}/job/${JOB}/api/json"; then
    echo "==> Оновлення job '${JOB}'"
    "${CURL[@]}" -X POST -H "Content-Type: application/xml" \
        --data-binary "@${CONFIG}" "${URL}/job/${JOB}/config.xml"
else
    echo "==> Створення job '${JOB}'"
    "${CURL[@]}" -X POST -H "Content-Type: application/xml" \
        --data-binary "@${CONFIG}" "${URL}/createItem?name=${JOB}"
fi

echo
echo "==> Job: ${URL}/job/${JOB}/"
