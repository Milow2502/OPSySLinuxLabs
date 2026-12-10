# Лабораторна робота №7 — Jenkins у Docker

**Мета:** розгорнути Jenkins (master + agent) у Docker, конфігурація як код.
**Дата:** 2026-12-04, Ubuntu Server, Docker + Compose v2

## Як влаштовано

- `jenkins-master` — контролер, `numExecutors: 0` (сам збірок не виконує), образ свій: `jenkins/jenkins:lts` + Docker CLI, плагіни з `plugins.txt` (git, workflow-aggregator, docker-workflow, configuration-as-code, ssh-agent, credentials-binding, timestamper, ws-cleanup)
- `jenkins-agent` (`agent-1`, мітка `linux`, 2 виконавці) — образ `inbound-agent` + інструменти: debhelper/devscripts, rpm/rpm2cpio, shellcheck, git, docker-ce-cli
- Мережа `spaios-net`, дані — volume `spaios_jenkins_home` (`/var/jenkins_home`)
- Агент підключається по WebSocket, тому порт 50000 назовні не відкрито

## Файли

```
docker-compose.yml          # сервіси, volume, мережа, ліміти
.env.example                # шаблон .env (справжній .env у git немає)
jenkins/master/Dockerfile, plugins.txt
jenkins/agent/Dockerfile
jenkins/casc/jenkins.yaml   # JCasC: юзер admin, агент, credential github-deploy-key
jenkins/bootstrap.sh        # підняти все однією командою
jenkins/job/config.xml      # job для лаб. №8
jenkins/create-job.sh       # створити/оновити job через API
```

## Ключові рішення в compose

- Порт тільки на localhost: `127.0.0.1:18080:8080` (8081 був зайнятий)
- Ліміти: master `mem_limit: 1536m`, агент `1g`; JVM `-Xmx1g`
- Сокет Docker з хоста монтується в обидва контейнери
- Агент додано в групу docker хоста: `group_add: ["982"]`, інакше `jenkins` не відкриє `/var/run/docker.sock`
- Секрети: пароль адміна — у `.env` (600, у `.gitignore`), deploy-key монтується read-only у `/run/secrets/github_deploy_key`, ключ read-only і лежить credential-ом `github-deploy-key` (JCasC читає його з файлу)
- JCasC монтується read-only у `/var/jenkins_home/casc_configs`

## Перший запуск

```bash
./jenkins/bootstrap.sh
```

Скрипт: генерує `.env` і deploy-key (якщо немає), піднімає master і чекає HTTP 200, додає host key GitHub, вичитує секрет агента в `.env`, піднімає агента. Повторний запуск безпечний.

## Результат перевірки

```
spaios-jenkins-master  Up  127.0.0.1:18080->8080/tcp
spaios-jenkins-agent   Up
Jenkins 2.580.3, master numExecutors=0, agent-1 online (2 виконавці)
Ліміти: 1610612736 / 1073741824 байт
```

## Проблеми і рішення

- Порт 8081 зайнятий → Jenkins на `127.0.0.1:18080`
- Плагін `blueocean` тягнув битий `sse-gateway` → прибрано з `plugins.txt`
- Агент не конектився по JNLP (порт 50000 закрито) → `webSocket: true` у JCasC
- Секрет агента — перший аргумент у JNLP, а не останній → виправлено парсинг у `bootstrap.sh`
- Мітки з пробілом не працювали → одна мітка `linux`
- Не було `known_hosts` на агенті → `ssh-keyscan github.com` у Dockerfile агента
- `docker: not found` на агенті (лаб. №8) → `docker-ce-cli` в образ агента
- `permission denied` на docker.sock → `group_add: ["982"]`

## Контрольні питання

1. **Jenkins** — контролер (UI, планування, конфіг), агенти (виконавці), плагіни, job і workspace.
2. **Jenkins у Docker** — відтворювано, ізольовано, легко оновлювати і обмежувати ресурси.
3. **Master/agent окремо** — контролер стабільний, агентів можна масштабувати і міняти інструменти.
4. **JCasC** — конфігурація Jenkins у YAML при старті: версіонується і відтворюється.
5. **Дані Jenkins** — у volume `spaios_jenkins_home` → `/var/jenkins_home`, переживають перестворення контейнера.
6. **Новий агент** — вузол у JCasC/UI + секрет + контейнер `inbound-agent` з `JENKINS_URL/NAME/SECRET`.
7. **docker.sock** — щоб пайплайн запускав контейнери на хості; привілей сильний, лише довіреним job.
8. **Обмеження ресурсів** — `mem_limit`/`cpus`, `-Xmx` для JVM, `timeout` і `buildDiscarder` у Pipeline.

## Самостійна робота

- Jenkins + агент у Docker ✅, мітки ✅, JCasC ✅, ліміти ✅, deploy-key ✅
- HTTPS/nginx — не треба (доступ тільки з localhost)
- Другий агент — поза завданням
