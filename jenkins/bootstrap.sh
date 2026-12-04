#!/bin/bash

# ===================================================
# Перший запуск середовища Jenkins (лабораторна №7).
#
# Робить:
#   1. генерує .env з паролем адміністратора (якщо немає);
#   2. генерує deploy-key для доступу до приватного репозиторію;
#   3. піднімає jenkins-master і чекає готовності;
#   4. вичитує секрет агента agent-1 і зберігає його в .env;
#   5. піднімає jenkins-agent.
#
# Повторний запуск безпечний: наявні .env і ключ не перезаписуються.
# ===================================================

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
cd "$ROOT"

MASTER_URL="http://127.0.0.1:18080"

# --- 1. .env ---
if [ ! -f .env ]; then
    PASS="$(openssl rand -base64 24 | tr -d '/+=' | cut -c1-16)"
    {
        echo "JENKINS_ADMIN_ID=admin"
        echo "JENKINS_ADMIN_PASSWORD=${PASS}"
    } > .env
    chmod 600 .env
    echo "==> Створено .env (пароль адміністратора згенеровано)"
fi

ADMIN_ID="$(grep '^JENKINS_ADMIN_ID=' .env | cut -d= -f2)"
ADMIN_PASS="$(grep '^JENKINS_ADMIN_PASSWORD=' .env | cut -d= -f2)"

# --- 2. deploy key ---
mkdir -p jenkins/secrets
if [ ! -f jenkins/secrets/github_deploy_key ]; then
    ssh-keygen -t ed25519 -N "" \
        -C "jenkins-deploy-key@$(hostname)" \
        -f jenkins/secrets/github_deploy_key -q
    echo "==> Згенеровано deploy key:"
    cat jenkins/secrets/github_deploy_key.pub
    echo "==> Додайте його як read-only deploy key у репозиторій:"
    echo "    gh repo deploy-key add jenkins/secrets/github_deploy_key.pub"
fi
chmod 600 jenkins/secrets/github_deploy_key

# --- 3. master ---
echo "==> Запуск jenkins-master..."
docker compose up -d jenkins-master

echo -n "==> Очікування Jenkins"
for _ in $(seq 1 60); do
    code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 3 \
            -u "${ADMIN_ID}:${ADMIN_PASS}" "${MASTER_URL}/api/json" || true)"
    if [ "$code" = "200" ]; then
        echo " готово"
        break
    fi
    echo -n "."
    sleep 5
done

if [ "${code:-000}" != "200" ]; then
    echo
    echo "!! Jenkins не відповів. Перевірте: docker compose logs jenkins-master" >&2
    exit 1
fi

# --- 3.5. known_hosts для git@github.com ---
echo "==> Додавання host key GitHub..."
docker exec -u jenkins spaios-jenkins-master sh -c \
    'mkdir -p ~/.ssh && ssh-keyscan -t ed25519,rsa github.com >> ~/.ssh/known_hosts 2>/dev/null; chmod 600 ~/.ssh/known_hosts' \
    >/dev/null 2>&1 || echo "   (пропущено: ssh-keyscan недоступний)"

# --- 4. секрет агента ---
SECRET="$(docker exec spaios-jenkins-master \
          cat /var/jenkins_home/nodes/agent-1/config.xml 2>/dev/null \
          | grep -oP '(?<=<secret>)[^<]+' | head -1 || true)"

if [ -z "$SECRET" ]; then
    # резервний спосіб — з JNLP-дескриптора: секрет це перший аргумент (hex)
    SECRET="$(curl -s -u "${ADMIN_ID}:${ADMIN_PASS}" \
              "${MASTER_URL}/computer/agent-1/slave-agent.jnlp" 2>/dev/null \
              | grep -oP '(?<=<argument>)[0-9a-f]{32,}' | head -1 || true)"
fi

if [ -z "$SECRET" ]; then
    echo "!! Не вдалося отримати секрет агента" >&2
    exit 1
fi

if grep -q '^JENKINS_AGENT_SECRET=' .env; then
    sed -i "s|^JENKINS_AGENT_SECRET=.*|JENKINS_AGENT_SECRET=${SECRET}|" .env
else
    echo "JENKINS_AGENT_SECRET=${SECRET}" >> .env
fi

# --- 5. agent ---
echo "==> Запуск jenkins-agent..."
docker compose up -d jenkins-agent

sleep 10
echo
echo "==> Статус:"
docker compose ps

echo
echo "==> Jenkins:      ${MASTER_URL}   (логін: ${ADMIN_ID})"
echo "==> Пароль:       див. .env (JENKINS_ADMIN_PASSWORD)"
echo "==> Агент:        agent-1 (label: linux agent)"
