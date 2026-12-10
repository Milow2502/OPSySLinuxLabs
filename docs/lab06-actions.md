# Лабораторна робота №6 — GitHub Actions

**Мета:** автоматична збірка RPM і DEB пакетів у GitHub Actions.

Файл: `.github/workflows/build-packages.yml`

### Jobs

- `lint` — `bash -n`, ShellCheck, запуск обох скриптів (ubuntu-latest)
- `build-rpm` — `packaging/rpm/build-rpm.sh` у контейнері Fedora, перевірка `rpm -qip`, артефакт `rpm-package`
- `build-deb` — `packaging/deb/build-deb.sh` у контейнері Ubuntu, перевірка `dpkg -I`, артефакт `deb-package`
- `release` — GitHub Release з пакетами, лише на теги `v*`

Тригери: push і PR у `main`, теги `v*`, ручний `workflow_dispatch`.
Права токена за замовчуванням `contents: read`, запис (`contents: write`) — тільки в `release`.

### Результат

- Run `47275274941` — ✅ success (lint ~9 с, RPM ~31 с, DEB ~51 с)
- Артефакти `rpm-package` і `deb-package` доступні на сторінці запуску

Висновок: кожен push у `main` автоматично перевіряє скрипти й збирає обидва пакети в чистих контейнерах.
