# Лабораторна робота №5 — Створення DEB-пакета

**Мета:** освоїти процес створення DEB-пакетів для дистрибутивів Linux на базі
Debian (Ubuntu, Debian, Linux Mint).

**Дата виконання:** 2026-12-04
**Середовище збірки:** контейнер `ubuntu:latest`, хост — Ubuntu

---

## 1. Структура пакета

```
packaging/deb/
├── build-deb.sh          # збірка у контейнері
└── debian/
    ├── control           # метадані та залежності
    ├── rules             # інструкції debhelper
    ├── install           # що і куди встановлювати (включно з /etc/count-files.conf)
    ├── changelog         # історія змін
    ├── copyright         # ліцензія (DEP-5)
    ├── postinst          # повідомлення після встановлення
    └── prerm             # повідомлення перед видаленням
```

Конфігураційний файл спільний з RPM-пакетом — `packaging/count-files.conf`
(`TARGET_DIR=/etc`); у DEB він потрапляє в `/etc/` і автоматично позначається
як conffile, тому правки користувача зберігаються при оновленні пакета.

`debian/compat` не створюється: рівень сумісності задано сучасною формою
`Build-Depends: debhelper-compat (= 13)` — це рекомендований спосіб для
debhelper 13+.

## 2. Файл `debian/control`

```
Source: count-files
Section: utils
Priority: optional
Maintainer: Serhiienko Oleksii <milow25022006@gmail.com>
Build-Depends: debhelper-compat (= 13)
Standards-Version: 4.6.2
Homepage: https://github.com/Milow2502/OPSySLinuxLabs
Rules-Requires-Root: no

Package: count-files
Architecture: all
Depends: ${misc:Depends},
         bash,
         coreutils,
         findutils
Description: Script to count regular files in /etc
 ...
```

`Architecture: all` — аналог `BuildArch: noarch` у RPM: пакет платформо-незалежний.

## 3. Файл `debian/rules`

```make
#!/usr/bin/make -f

%:
	dh $@
```

Мінімальний rules: усю роботу (копіювання файлів, стиснення man-сторінки,
md5sums, контрольні скрипти) виконує `dh`. Замість `override_dh_auto_install`
використано декларативний `debian/install` — це коротше і не дублює логіку:

```
count_files usr/bin/
packaging/man/count_files.1 usr/share/man/man1/
packaging/count-files.conf etc/
```

## 4. Версія пакета

Використано **native-пакет** з версією `1.0` (без Debian-ревизії), як і
передбачає `dh_make --native` з методичних вказівок. Варіант `1.0-1` для
native-пакета неприпустимий — `dpkg-buildpackage` завершується помилкою
«native package version may not have a revision». Для версії з ревизією
потрібен формат `3.0 (quilt)` та orig-архів.

## 5. Збірка

```bash
./packaging/deb/build-deb.sh
```

Результат:

```
dpkg-deb: building package 'count-files' in '../count-files_1.0_all.deb'.
==> Готово:
-rw-r--r-- 1 root oleksii 3.8K Dec 10 13:29 dist/deb/count-files_1.0_all.deb
```

## 6. Перевірка пакета

### Метадані (`dpkg -I`)

```
 new Debian package, version 2.0.
 size 3178 bytes: control archive=590 bytes.
 Package: count-files
 Version: 1.0
 Architecture: all
 Maintainer: Serhiienko Oleksii <milow25022006@gmail.com>
 Installed-Size: 14
 Depends: bash, coreutils, findutils
 Section: utils
 Priority: optional
 Homepage: https://github.com/Milow2502/OPSySLinuxLabs
 Description: Script to count regular files in /etc
```

### Вміст (`dpkg -c`)

```
-rw-r--r-- root/root   275 ./etc/count-files.conf
-rwxr-xr-x root/root  1483 ./usr/bin/count_files
-rw-r--r-- root/root   256 ./usr/share/doc/count-files/changelog.gz
-rw-r--r-- root/root  1017 ./usr/share/doc/count-files/copyright
-rw-r--r-- root/root   648 ./usr/share/man/man1/count_files.1.gz
```

### Встановлення, запуск, видалення

```
$ dpkg -i count-files_1.0_all.deb
Setting up count-files (1.0) ...
count-files installed to /usr/bin/count_files
config: /etc/count-files.conf
usage:  count_files   (manual: man count_files)

$ count_files
======================================
Підрахунок файлів у директорії /etc
======================================

Кількість звичайних файлів: 42

(Директорії та символічні посилання не враховані)

$ dpkg -s count-files
Status: install ok installed
Version: 1.0
Depends: bash, coreutils, findutils

$ dpkg -r count-files
Removing count-files ...
Removing count-files (1.0) ...
```

Повний лог: [`docs/logs/lab05-deb.txt`](logs/lab05-deb.txt).

## 7. Порівняння RPM та DEB (п. 5.4, завдання 4)

| Аспект | RPM | DEB |
|--------|-----|-----|
| Інструмент збірки | `rpmbuild` + spec | `dpkg-buildpackage` + `debian/` |
| Опис пакета | один spec-файл | набір файлів у `debian/` |
| Встановлення | `rpm -ivh` | `dpkg -i` |
| Видалення | `rpm -e` | `dpkg -r` / `apt remove` |
| Метадані | `rpm -qip`, `rpm -qlp` | `dpkg -I`, `dpkg -c` |
| Залежності | `Requires:` | `Depends:` |
| Скрипти | `%pre`, `%post` | `preinst`, `postinst` |
| Підпис | GPG (`rpm --addsign`) | GPG (`debsign`) |
| Архітектурно-незалежні | `BuildArch: noarch` | `Architecture: all` |
| Репозиторій | `dnf`/`yum` | `apt` |

## 8. Відповіді на контрольні питання

**1. Яка структура DEB-пакета?**
`ar`-архів із трьох частин: `debian-binary` (версія формату, «2.0»),
`control.tar.gz` (control, md5sums, maintainer-скрипти) і `data.tar.gz`
(самі файли зі шляхами відносно кореня).

**2. Для чого використовується файл `debian/control`?**
Містить метадані джерела (Source, Maintainer, Build-Depends) та бінарного
пакета (Package, Architecture, Depends, Description). З нього генерується
`control` усередині архіву, за яким `dpkg`/`apt` вирішують залежності.

**3. Що таке debhelper і для чого він потрібен?**
Набір команд `dh_*`, що автоматизують типові кроки збірки: встановлення файлів,
стиснення man-сторінок, генерація md5sums, обробка maintainer-скриптів.
`dh $@` у `debian/rules` викликає потрібну послідовність.

**4. Як вказати залежності пакета в DEB?**
Полем `Depends:` у `debian/control` (можна з версіями: `bash (>= 5.0)`).
Для збірки — `Build-Depends:`. Підстановки `${misc:Depends}`, `${shlibs:Depends}`
заповнює `dpkg-shlibdeps`/`dh_gencontrol`.

**5. Яка різниця між `dpkg` та `apt`?**
`dpkg` працює з локальними `.deb`-файлами і не вміє завантажувати пакети чи
розв'язувати залежності. `apt` — надбудова над `dpkg`, яка працює з
репозиторіями, завантажує пакети та автоматично ставить відсутні залежності.

## 9. Завдання для самостійної роботи

| Пункт | Статус |
|-------|--------|
| 1. Додати конфігураційний файл | ✅ `packaging/count-files.conf` → `/etc/count-files.conf` (conffile) |
| 2. Скрипти `postinst` / `prerm` | ✅ `debian/postinst`, `debian/prerm` — повідомлення при встановленні/видаленні |
| 3. PPA-репозиторій на Launchpad | ⏳ (потребує окремого акаунта Launchpad) |
| 4. Порівняти RPM та DEB | ✅ див. таблицю вище |
