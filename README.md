# OPSySLinuxLabs

Лабораторні роботи з дисципліни **«Системне програмування та адміністрування операційних систем»**.

**Виконав:** Сергієнко Олексій, група ПІ-242

Всі лаби були виконані на Лінукс Сервері Milow-server

## Зміст репозиторію

Лабораторна робота:

1 - Реєстрація облікового запису на GitHub `docs/lab01-github.md` 

2 - Створення Bash-скрипта для підрахунку файлів `docs/lab02-bash.md`

3 - Завантаження проєкту на GitHub |  `docs/lab03-git.md`

4 - Створення RPM-пакета  `docs/lab04-rpm.md`

5 - Створення DEB-пакета  `docs/lab05-deb.md`

6 - GitHub Actions для збірки пакетів  `docs/lab06-actions.md` 

7 - Docker-середовище для Jenkins  `docs/lab07-jenkins.md`

8 - Jenkins Pipeline `docs/lab08-pipeline.md`


---

## Лабораторна робота №2 — Bash-скрипт

 `count_files.sh`

Базова версія за методичними вказівками: рахує **звичайні файли** у `/etc`,
не враховуючи директорії та символічні посилання.

```bash
chmod +x count_files.sh
./count_files.sh
```

## `count_files_ext.sh`

- `-d, --dir` — довільна директорія замість `/etc`;
- `-e, --ext` — фільтр за розширенням файлів;
- `-r, --recursive` — рекурсивний обхід піддиректорій;
- підрахунок загального розміру знайдених файлів.

```bash
./count_files_ext.sh                       # /etc, без рекурсії
./count_files_ext.sh -d /var/log -e log    # тільки *.log у /var/log
./count_files_ext.sh -d /etc -r -e conf    # рекурсивно усі *.conf
```


## Примітки

- Усі команди перевірено на Ubuntu (ядро 7.0.0), оболонка Bash 5.x.
- Скрипти використовують стандартні утиліти `coreutils` та `findutils`,
  жодних зовнішніх залежностей.
- Звіти по кожній лабораторній — у `docs/labXX-*.md`.

## Ліцензія

GPL-3.0-or-later — див. [LICENSE](LICENSE).
