# Лабораторна робота №7. Docker-середовище для Jenkins

**Дисципліна:** Системне програмування та адміністрування операційних систем
**Виконав:** Сергієнко Олексій, група ПІ-242
**Дата виконання:** 04.12.2026
**Середовище:** Ubuntu Server, Docker 28.x, Docker Compose v2

---

## 1. Мета роботи

Розгорнути Jenkins у Docker-контейнерах: контролер (master) і агент (agent),
налаштувати конфігурацію як код (JCasC), обмежити ресурси, забезпечити
збереження даних і безпечний доступ до приватного Git-репозиторію.

---

## 2. Архітектура середовища

```
                 ┌──────────────────────────────┐
   localhost     │  spaios-jenkins-master       │
   18080 ───────▶│  jenkins/jenkins:lts         │
                 │  JCasC + Docker CLI          │
                 │  mem_limit 1536m             │
                 └───────────┬──────────────────┘
                             │ spaios-net (bridge)
                             │ WebSocket (JNLP over HTTP)
                 ┌───────────▼──────────────────┐
                 │  spaios-jenkins-agent        │
                 │  jenkins/inbound-agent       │
                 │  rpm, debhelper, shellcheck  │
                 │  mem_limit 1g                │
                 └──────────────────────────────┘
```

| Компонент | Роль |
|-----------|------|
| `jenkins-master` | контролер: веб-інтерфейс, планування, зберігання конфігурації, `numExecutors: 0` |
| `jenkins-agent` | виконавець збірок: інструменти пакування (RPM/DEB), 2 виконавці |
| `spaios-net` | внутрішня bridge-мережа проєкту `spaios` |
| `spaios_jenkins_home` | named volume для `/var/jenkins_home` (переживає перестворення контейнера) |

Контролер навмисно не виконує збірок (`numExecutors: 0`) — це рекомендована
практика: усі задачі виконуються на агентах, а контролер залишається стабільним.

---

## 3. Файли проєкту

| Файл | Призначення |
|------|-------------|
| `docker-compose.yml` | опис сервісів, томів, мережі, лімітів |
| `.env.example` | шаблон локального `.env` (без секретів); справжній `.env` у Git не комітиться |
| `jenkins/master/Dockerfile` | образ контролера: Jenkins LTS + Docker CLI |
| `jenkins/master/plugins.txt` | список плагінів, що встановлюються у образ |
| `jenkins/agent/Dockerfile` | образ агента: inbound-agent + інструменти збірки |
| `jenkins/casc/jenkins.yaml` | конфігурація Jenkins як код (JCasC) |
| `jenkins/bootstrap.sh` | підйом середовища «однією командою» |
| `jenkins/job/config.xml` | опис pipeline-job (лабораторна №8) |
| `jenkins/create-job.sh` | створення/оновлення job через REST API |

---

## 4. Конфігурація Docker Compose

Ключові рішення:

- **Порт назовні не відкривається:** `127.0.0.1:18080:8080`. Jenkins доступний
  лише з самого сервера (через SSH-тунель за потреби).
  Порт `8081` був зайнятий іншим сервісом, тому використано `18080`.
- **Ліміти пам'яті:** `mem_limit: 1536m` для контролера і `1g` для агента,
  щоб CI не міг витіснити інші 12 контейнерів на сервері.
- **Docker CLI:** у контролер встановлено `docker-ce-cli` і
  `docker-compose-plugin`, а сокет `/var/run/docker.sock` монтується з хоста.
  Це дозволяє запускати `docker`-команди у пайплайнах без Docker-in-Docker.
  Docker CLI встановлено також в образ агента (стадії install-тестів
  лабораторної №8 запускають sibling-контейнери), а користувача `jenkins`
  додано в групу `docker` хоста (`group_add: ["982"]`) — інакше він не може
  відкрити `/var/run/docker.sock`.
- **JCasC:** каталог `jenkins/casc` монтується read-only у
  `/var/jenkins_home/casc_configs`, шлях задається `CASC_JENKINS_CONFIG`.
- **Секрети:** приватний deploy-key монтується read-only у
  `/run/secrets/github_deploy_key`; пароль адміністратора зберігається у `.env`
  (`chmod 600`, файл у `.gitignore`).

Фрагмент `docker-compose.yml`:

```yaml
services:
  jenkins-master:
    build: ./jenkins/master
    image: spaios/jenkins-master:lts
    ports:
      - "127.0.0.1:18080:8080"
    volumes:
      - jenkins_home:/var/jenkins_home
      - /var/run/docker.sock:/var/run/docker.sock
      - ./jenkins/casc:/var/jenkins_home/casc_configs:ro
      - ./jenkins/secrets/github_deploy_key:/run/secrets/github_deploy_key:ro
    mem_limit: 1536m
```

---

## 5. Образ контролера

`jenkins/master/Dockerfile`:

1. База — `jenkins/jenkins:lts` (Jenkins **2.580.3**).
2. Встановлюються `git`, `curl`, `make`, `docker-ce-cli`,
   `docker-compose-plugin` з офіційного репозиторію Docker.
3. Плагіни ставляться на етапі збірки образу через `jenkins-plugin-cli`:

```
git
workflow-aggregator
docker-workflow
configuration-as-code
ssh-agent
credentials-binding
timestamper
ws-cleanup
```

Такий підхід робить образ відтворюваним: перелік плагінів версіонований разом
з кодом.

---

## 6. Образ агента

`jenkins/agent/Dockerfile` базується на `jenkins/inbound-agent:latest` і додає:

- `build-essential`, `dpkg-dev`, `debhelper`, `devscripts`, `fakeroot` — для DEB;
- `rpm`, `rpm2cpio`, `cpio` — для RPM;
- `shellcheck` — статичний аналіз Bash-скриптів;
- `docker-ce-cli` — щоб Pipeline запускав контейнери для install-тестів
  (збірки №9–10 показали: без CLI — `docker: not found`, а bind-mount у
  sibling-контейнер не працює для workspace агента, тому пакети передаються
  через stdin);
- `git`, `curl`, `ca-certificates`;
- `known_hosts` з ключами GitHub (`ssh-keyscan`), щоб `git` на агенті
  проходив перевірку host key.

---

## 7. Конфігурація як код (JCasC)

`jenkins/casc/jenkins.yaml` описує:

```yaml
jenkins:
  systemMessage: "OPSySLinuxLabs — CI/CD (лабораторні №7–8)"
  numExecutors: 0
  securityRealm:
    local:
      allowsSignup: false
      users:
        - id: "${JENKINS_ADMIN_ID:-admin}"
          password: "${JENKINS_ADMIN_PASSWORD:-admin}"
  authorizationStrategy:
    loggedInUsersCanDoAnything:
      allowAnonymousRead: false
  nodes:
    - permanent:
        name: "agent-1"
        labelString: "linux"
        remoteFS: "/home/jenkins/agent"
        numExecutors: 2
        launcher:
          jnlp:
            webSocket: true
unclassified:
  location:
    url: "http://localhost:18080/"
credentials:
  system:
    domainCredentials:
      - credentials:
          - basicSSHUserPrivateKey:
              id: "github-deploy-key"
              username: "git"
              privateKeySource:
                directEntry:
                  privateKey: "${readFile:/run/secrets/github_deploy_key}"
```

Особливості:

- пароль адміністратора підставляється зі змінних середовища (`.env`);
- агент підключається через **WebSocket**, тому окремий порт 50000 не публікується;
- приватний ключ читається безпосередньо з файлу-секрету під час старту;
- після першого старту Jenkins генерує секрет агента, який `bootstrap.sh`
  записує у `.env` як `JENKINS_AGENT_SECRET`.

---

## 8. Перший запуск

```bash
cd ~/labs/OPSySLinuxLabs
./jenkins/bootstrap.sh
```

Скрипт виконує:

1. генерує `.env` з випадковим паролем адміністратора (якщо файлу немає);
2. генерує ed25519 deploy-key (якщо немає) і нагадує додати його в GitHub;
3. піднімає `jenkins-master` і чекає HTTP 200 на `/api/json`;
4. додає host key GitHub у `known_hosts` контролера;
5. вичитує секрет агента з `nodes/agent-1/config.xml` (або з JNLP-дескриптора)
   і зберігає його у `.env`;
6. піднімає `jenkins-agent` і показує статус.

Повторний запуск безпечний: наявні `.env` і ключ не перезаписуються.

---

## 9. Результати перевірки

```
$ docker compose ps
NAME                    IMAGE                         STATUS          PORTS
spaios-jenkins-agent    spaios/jenkins-agent:latest   Up 3 minutes
spaios-jenkins-master   spaios/jenkins-master:lts     Up 5 minutes    127.0.0.1:18080->8080/tcp
```

| Параметр | Значення |
|----------|----------|
| Версія Jenkins | 2.580.3 (LTS) |
| Адреса | `http://127.0.0.1:18080/` |
| Контролер | `numExecutors: 0`, online |
| Агент `agent-1` | online, idle, `numExecutors: 2` |
| Ліміт пам'яті контролера | 1 610 612 736 байт (1536 MiB) |
| Ліміт пам'яті агента | 1 073 741 824 байти (1024 MiB) |
| Плагіни | 77 (git, workflow-aggregator, docker-workflow, configuration-as-code, ssh-agent, credentials-binding, timestamper, ws-cleanup та ін.) |
| Credential | `github-deploy-key` (SSH, read-only deploy key) |

Повний лог перевірки: [`docs/logs/lab07-run.txt`](logs/lab07-run.txt).

---

## 10. Заходи безпеки та ізоляції

1. Jenkins слухає лише `127.0.0.1` — назовні не відкритий.
2. Анонімний доступ заборонений, реєстрація користувачів вимкнена.
3. Пароль адміністратора — випадковий, зберігається у `.env` з правами `600`.
4. Deploy-key має права **read-only** і не може нічого записати в репозиторій.
5. Приватний ключ не потрапляє в образ і в Git — монтується як секрет.
6. Контейнери мають ліміти пам'яті; `docker prune`, `restart` і зупинка
   сторонніх контейнерів не використовувались.
7. Використовується окремий compose-проєкт `spaios` і власна мережа.

---

## 11. Типові проблеми та їх вирішення

| Проблема | Причина | Рішення |
|----------|---------|---------|
| `Bind for 127.0.0.1:8081 failed` | порт зайнятий іншим сервісом | перенесено на `127.0.0.1:18080` |
| `ClassNotFoundException: ssegateway...` | плагін `blueocean` тягнув несумісний `sse-gateway` | прибрано `blueocean` з `plugins.txt` |
| `Invalid configuration elements ... : secrets` | у новій версії Jenkins JCasC не приймає `secrets` у JNLP-launcher | секрет агента вичитується скриптом і передається через env |
| Агент: `None of the protocols were accepted` | JNLP-порт 50000 не опублікований | увімкнено `webSocket: true` |
| `class hudson.slaves.JNLPLauncher` не бачить агента | у JNLP-дескрипторі секрет — **перший** аргумент, а не останній | виправлено парсинг у `bootstrap.sh` |
| `There are no nodes with the label 'linux agent'` | label з пробілом сприймався як одна мітка | використано однослівну мітку `linux` |
| `known_hosts file does not exist` на агенті | в образі агента не було ключів GitHub | додано `ssh-keyscan` у Dockerfile |
| `docker: not found` на агенті (лаб. №8, збірка №9) | в образі агента не було Docker CLI | встановлено `docker-ce-cli` в `jenkins/agent/Dockerfile`, перезібрано тільки образ агента |
| `permission denied` на `/var/run/docker.sock` | користувач `jenkins` не в групі `docker` хоста | `group_add: ["982"]` для сервісу агента в compose |

---

## 12. Відповіді на контрольні питання

**1. Що таке Jenkins і з яких компонентів він складається?**
Jenkins — сервер автоматизації з відкритим кодом. Основні частини: контролер
(веб-UI, планувальник, зберігання конфігурації), агенти (виконавці збірок),
плагіни (розширення функціональності), робочі простори (workspace) і job'и.

**2. Які переваги розгортання Jenkins у Docker?**
Відтворюваність (образ фіксує версію і плагіни), ізоляція від хост-системи,
просте оновлення (перезібрати образ), однакове середовище на всіх машинах,
зручне керування ресурсами та мережею.

**3. Навіщо розділяти контролер і агентів?**
Контролер не виконує важких збірок і залишається стабільним; агенти можна
масштабувати, запускати з різними інструментами (RPM/DEB/Windows) і
перезапускати без downtime веб-інтерфейсу.

**4. Що таке JCasC?**
Configuration as Code — плагін, що дозволяє описати конфігурацію Jenkins у
YAML і застосувати її під час старту. Переваги: версіонування, code review,
відтворюваність, відсутність «ручних» налаштувань у UI.

**5. Як зберігаються дані Jenkins?**
У named volume `spaios_jenkins_home`, змонтованому в `/var/jenkins_home`.
При перестворенні контейнера job'и, збірки, плагіни та користувачі зберігаються.

**6. Як додати нового агента?**
Описати вузол у JCasC (або через UI), згенерувати секрет, запустити контейнер
`jenkins/inbound-agent` з `JENKINS_URL`, `JENKINS_AGENT_NAME`, `JENKINS_SECRET`
(і `JENKINS_WEB_SOCKET=true`, якщо порт 50000 не публікується).

**7. Навіщо монтувати `/var/run/docker.sock`?**
Щоб Jenkins міг керувати Docker на хості (запускати контейнери для збірок,
`docker build`, `docker compose`). Водночас це потужний привілей — монтування
дозволено лише довіреним пайплайнам.

**8. Як обмежити споживання ресурсів CI?**
Через `mem_limit`/`cpus` у compose, `JAVA_OPTS=-Xmx1g` для JVM, ліміти
`timeout` і `buildDiscarder` у пайплайні, а також окремий том і мережу.

---

## 13. Статус завдань для самостійної роботи

| Завдання | Статус |
|----------|--------|
| Розгорнути Jenkins у Docker | ✅ виконано |
| Налаштувати агента та мітки | ✅ виконано |
| Описати конфігурацію через JCasC | ✅ виконано |
| Обмежити ресурси контейнерів | ✅ виконано |
| Доступ до приватного репозиторію через deploy-key | ✅ виконано |
| HTTPS / реверс-проксі (nginx + TLS) | ⏳ не вимагалося (доступ лише з localhost) |
| Другий агент з іншим набором інструментів | ⏳ поза межами завдання |

---

## 14. Висновок

Розгорнуто відтворюване CI-середовище Jenkins у Docker: контролер без
виконавців, окремий агент з інструментами пакування, конфігурація як код,
ліміти ресурсів і безпечний read-only доступ до приватного репозиторію.
Середовище готове до виконання пайплайна лабораторної роботи №8.
