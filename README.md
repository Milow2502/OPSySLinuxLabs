# OPSySLinuxLabs

Лабораторні роботи з дисципліни **«Системне програмування та адміністрування операційних систем»**.

Спеціальність F2 — «Інженерія програмного забезпечення», перший (бакалаврський) рівень.

**Виконав:** Сергієнко Олексій, група ПІ-242

---

## Зміст репозиторію

| № | Лабораторна робота | Файли | Статус |
|---|--------------------|-------|--------|
| 1 | Реєстрація облікового запису на GitHub | `docs/lab01-github.md` | ✅ |
| 2 | Створення Bash-скрипта для підрахунку файлів | `count_files.sh`, `count_files_ext.sh`, `docs/lab02-bash.md` | ✅ |
| 3 | Завантаження проєкту на GitHub | `README.md`, `.gitignore`, `docs/lab03-git.md` | ✅ |
| 4 | Створення RPM-пакета | `packaging/rpm/`, `docs/lab04-rpm.md` | ✅ |
| 5 | Створення DEB-пакета | `packaging/deb/`, `docs/lab05-deb.md` | ✅ |
| 6 | GitHub Actions для збірки пакетів | `.github/workflows/`, `docs/lab06-actions.md` | ✅ |
| 7 | Docker-середовище для Jenkins | `jenkins/`, `docker-compose.yml`, `docs/lab07-jenkins.md` | ✅ |
| 8 | Jenkins Pipeline | `Jenkinsfile`, `docs/lab08-pipeline.md` | ✅ |

---

## Лабораторна робота №2 — Bash-скрипт

### `count_files.sh`

Базова версія за методичними вказівками: рахує **звичайні файли** у `/etc`,
не враховуючи директорії та символічні посилання.

```bash
chmod +x count_files.sh
./count_files.sh
```

Приклад виводу:

```
======================================
Підрахунок файлів у директорії /etc
======================================

Кількість звичайних файлів: 89

(Директорії та символічні посилання не враховані)
```

### `count_files_ext.sh`

Розширена версія (завдання для самостійної роботи, п. 2.4):

- `-d, --dir` — довільна директорія замість `/etc`;
- `-e, --ext` — фільтр за розширенням файлів;
- `-r, --recursive` — рекурсивний обхід піддиректорій;
- підрахунок загального розміру знайдених файлів.

```bash
./count_files_ext.sh                       # /etc, без рекурсії
./count_files_ext.sh -d /var/log -e log    # тільки *.log у /var/log
./count_files_ext.sh -d /etc -r -e conf    # рекурсивно усі *.conf
```

Карта відповідності вимогам п. 2.4:

| Пункт завдання | Реалізація |
|----------------|------------|
| 1. Файли з певним розширенням | опція `-e` |
| 2. Директорія як параметр | опція `-d` |
| 3. Рекурсивний підрахунок | опція `-r` |
| 4. Загальний розмір файлів | рядок `Загальний розмір` |

---

## Пакети та CI/CD

| Що | Як |
|----|----|
| Зібрати RPM | `./packaging/rpm/build-rpm.sh` → `dist/rpm/` |
| Зібрати DEB | `./packaging/deb/build-deb.sh` → `dist/deb/` |
| GitHub Actions | `.github/workflows/build-packages.yml` (lint + RPM + DEB, реліз на тег `v*`) |
| Jenkins | `./jenkins/bootstrap.sh` → `http://127.0.0.1:18080/` |
| Pipeline job | `./jenkins/create-job.sh --build` |

Детальні звіти: [RPM](docs/lab04-rpm.md), [DEB](docs/lab05-deb.md),
[GitHub Actions](docs/lab06-actions.md), [Jenkins](docs/lab07-jenkins.md),
[Pipeline](docs/lab08-pipeline.md).

---

## Примітки

- Усі команди перевірено на Ubuntu (ядро 7.0.0), оболонка Bash 5.x.
- Скрипти використовують стандартні утиліти `coreutils` та `findutils`,
  жодних зовнішніх залежностей.
- Звіти по кожній лабораторній — у `docs/labXX-*.md`, повні логи
  реальних запусків — у `docs/logs/`.

## Ліцензія

GPL-3.0-or-later — див. [LICENSE](LICENSE).
