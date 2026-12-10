# Лабораторна робота №8 — Jenkins Pipeline

**Мета:** Pipeline, який сам перевіряє скрипти, збирає RPM+DEB, ставить пакети в контейнери й запускає встановлений скрипт.
**Дата:** 2026-12-04, фінальна збірка №11 — 2026-12-10

Файл: `Jenkinsfile` (job `OPSySLinuxLabs`, SCM по `github-deploy-key`, гілка `*/main`, `scriptPath: Jenkinsfile`).

## Стадії

```
Checkout -> Lint -> Test Script -> Build RPM -> Build DEB -> Verify Packages
         -> Test RPM Installation -> Test DEB Installation -> post (archive + cleanWs)
```

- **Lint** — `bash -n` + `shellcheck` усіх скриптів
- **Test Script** — запуск `count_files.sh` і `count_files_ext.sh`
- **Build RPM / DEB** — на агенті, `rpm -qip` / `dpkg -I` після збірки
- **Verify Packages** — `rpm -qlp`, `dpkg -c` (у пакетах є `/etc/count-files.conf`)
- **Test RPM Installation** — у контейнері `fedora:latest`: `rpm -ivh --nosignature`, перевірка файлів, `count_files` → 53 файли, `rpm -e`
- **Test DEB Installation** — у контейнері `ubuntu:latest`: `dpkg -i`, перевірка файлів, `count_files` → 42 файли, `dpkg -r`

Пакет у контейнер передається через stdin (tar), а не bind-mount: демон Docker на хості не бачить workspace усередині контейнера агента.

Налаштування пайплайна: агент `agent-1` (мітка `linux`), `timestamps()`, таймаут 20 хв, зберігається 10 збірок. В `post/always` спочатку `archiveArtifacts`, потім `cleanWs()` — інакше артефакти зітруться.

Створення/оновлення job:

```bash
./jenkins/create-job.sh          # створити або оновити job
./jenkins/create-job.sh --build  # + запустити збірку
```

## Результат

- Build **№11 — SUCCESS**, 44,3 с, коміт `3397b73`
- RPM `count-files-1.0-1.noarch.rpm` (8957 байт), DEB `count-files_1.0_all.deb` (3900 байт)
- Артефакти в `jobs/OPSySLinuxLabs/builds/11/archive/dist/...`

Історія останніх спроб:

- №9 FAILURE — `docker: not found` на агенті → додано Docker CLI в образ агента
- №10 FAILURE — bind-mount: `/packages` порожній → пакети через stdin (tar)
- №11 SUCCESS — усі етапи пройдено

## Контрольні питання

1. **Jenkins Pipeline** — процес збірки як код у `Jenkinsfile`, виконує контролер на агентах.
2. **Declarative vs Scripted** — declarative має строгу структуру і читабельний, scripted — довільний Groovy, гнучкіший але складніший.
3. **Jenkinsfile у Git** — версіонування, відтворюваність, CI змінюється разом з кодом.
4. **`agent` / `stages` / `steps` / `post`** — де виконувати / етапи / кроки етапу / дії після завершення.
5. **`checkout scm`** — клонування репозиторію job-а на агенті з налаштованими credentials.
6. **Доступ до приватного репо** — окремий read-only SSH deploy-key як credential Jenkins.
7. **Артефакти** — `archiveArtifacts` копіює файли в `builds/<n>/archive`, fingerprint для відстеження.
8. **Відтворюваність** — фіксовані образи, `Jenkinsfile` у Git, чистий workspace кожної збірки.

## Самостійна робота

- Декларативний Pipeline ✅, етапи лінт/тест/збірки/install-тести ✅
- Паралельні стадії RPM/DEB — можливе розширення, не вимагалося
- Публікація пакетів — через GitHub Actions (лаб. №6)

Висновок: пайплайн із чистого репозиторію сам проходить перевірки, збирає обидва пакети, ставить їх у контейнери своїх дистрибутивів і запускає встановлений скрипт. Фінальна збірка №11 — SUCCESS.
