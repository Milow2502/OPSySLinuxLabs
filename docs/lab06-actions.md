# Лабораторна робота №6 — GitHub Actions

**Мета:** автоматична збірка RPM і DEB пакетів у GitHub Actions.

Файл: `.github/workflows/build-packages.yml`

## Jobs

- `lint` — `bash -n`, ShellCheck, запуск обох скриптів (ubuntu-latest)
- `build-rpm` — `packaging/rpm/build-rpm.sh` у контейнері Fedora, перевірка `rpm -qip`, артефакт `rpm-package`
- `build-deb` — `packaging/deb/build-deb.sh` у контейнері Ubuntu, перевірка `dpkg -I`, артефакт `deb-package`
- `release` — GitHub Release з пакетами, лише на теги `v*`

Тригери: push і PR у `main`, теги `v*`, ручний `workflow_dispatch`.
Права токена за замовчуванням `contents: read`, запис (`contents: write`) — тільки в `release`.

## Результат

- Run `47275274941` — ✅ success (lint ~9 с, RPM ~31 с, DEB ~51 с)
- Артефакти `rpm-package` і `deb-package` доступні на сторінці запуску

## Контрольні питання

1. **GitHub Actions** — вбудований CI/CD: workflow у YAML запускаються на події репозиторію.
2. **Workflow / job / step** — весь процес / набір кроків на одному runner / одна команда чи action.
3. **Артефакти** — результати збірки після завершення job, можна завантажити або передати іншим job.
4. **Обмеження прав токена** — блок `permissions` на рівні workflow/job.
5. **Push vs тег** — push збирає пакети, тег `v*` додатково публікує Release.

Висновок: кожен push у `main` автоматично перевіряє скрипти й збирає обидва пакети в чистих контейнерах.
