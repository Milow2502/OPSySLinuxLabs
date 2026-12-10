# Лабораторна робота №4 — Створення RPM-пакета

**Мета:** освоїти процес створення RPM-пакетів для дистрибутивів Linux на базі
Red Hat (Fedora, CentOS, RHEL, Oracle Linux).

**Дата виконання:** 2026-12-04
**Середовище збірки:** контейнер `fedora:latest` (Fedora 45), хост — Ubuntu

---

## 1. Чому збірка в контейнері

Хостова система — Ubuntu, де інструменти RPM-збірки або відсутні, або відрізняються
від канонічних. Тому `rpmbuild` виконується у контейнері `fedora:latest`:
це той самий підхід, що використовується у CI (лаб. №6) і в Jenkins (лаб. №8).

Переваги: відтворюваність, жодних змін у хосповій системі, офіційні макроси Fedora
(`%{_bindir}`, `%{_mandir}`, `%{?dist}`).

## 2. Структура файлів

```
packaging/rpm/
├── count-files.spec     # spec-файл пакета
└── build-rpm.sh         # скрипт збірки у контейнері
packaging/
├── count-files.conf     # конфігураційний файл -> /etc/count-files.conf
└── man/
    └── count_files.1    # man-сторінка (спільна для RPM і DEB)
```

## 3. Spec-файл

```spec
Name:           count-files
Version:        1.0
Release:        1%{?dist}
Summary:        Script to count regular files in /etc
License:        GPL-3.0-or-later
URL:            https://github.com/Milow2502/OPSySLinuxLabs
Source0:        %{name}-%{version}.tar.gz
BuildArch:      noarch
Requires:       bash
Requires:       coreutils
Requires:       findutils

%description
A Bash script that counts the number of regular files
in the /etc directory, excluding directories and symbolic links.
The package also ships a manual page and a configuration
file (/etc/count-files.conf, TARGET_DIR=/etc).

%prep
%setup -q

%install
mkdir -p %{buildroot}%{_bindir}
mkdir -p %{buildroot}%{_mandir}/man1
mkdir -p %{buildroot}%{_sysconfdir}
install -m 755 count_files.sh %{buildroot}%{_bindir}/count_files
install -m 644 count_files.1 %{buildroot}%{_mandir}/man1/count_files.1
install -m 644 count-files.conf %{buildroot}%{_sysconfdir}/count-files.conf

%post
echo "count-files installed to %{_bindir}/count_files"
echo "usage: count_files   (manual: man count_files)"

%files
%{_bindir}/count_files
%{_mandir}/man1/count_files.1*
%config(noreplace) %{_sysconfdir}/count-files.conf

%changelog
* Fri Dec 04 2026 Serhiienko Oleksii Pi-242 <milow25022006@gmail.com> - 1.0-1
- Initial package release
```

Ключові рішення:

- `BuildArch: noarch` — пакет містить лише shell-скрипт, тому не залежить від архітектури;
- `Requires` — явно вказані `bash`, `coreutils` (`wc`), `findutils` (`find`);
- окремі `mkdir -p` для `%{_bindir}`, `%{_mandir}/man1` і `%{_sysconfdir}` — щоб `install` не падав;
- `%post` інформує про встановлення (завдання п. 4.4, п. 3);
- man-сторінка входить до пакета (завдання п. 4.4, п. 1);
- конфігураційний файл позначається `%config(noreplace)`, щоб зміни
  користувача в `/etc/count-files.conf` не перезатиралися при оновленні.

## 4. Збірка

```bash
./packaging/rpm/build-rpm.sh
```

Скрипт монтує репозиторій у контейнер лише для читання (`:ro`), збирає пакет
і складає артефакт у `dist/rpm/`.

Результат:

```
Wrote: /root/rpmbuild/SRPMS/count-files-1.0-1.fc45.src.rpm
Wrote: /root/rpmbuild/RPMS/noarch/count-files-1.0-1.fc45.noarch.rpm
==> Готово:
-rw-r--r-- 1 root oleksii 9.3K Dec 10 13:28 dist/rpm/count-files-1.0-1.fc45.noarch.rpm
```

## 5. Перевірка пакета

### Метадані (`rpm -qip`)

```
Name         : count-files
Version      : 1.0
Release      : 1.fc45
Architecture : noarch
Group        : Unspecified
Size         : 2410
License      : GPL-3.0-or-later
Signature    : (none)
Source RPM   : count-files-1.0-1.fc45.src.rpm
Build Date   : Thu Dec 10 13:28:38 2026
URL          : https://github.com/Milow2502/OPSySLinuxLabs
Summary      : Script to count regular files in /etc
Description  :
A Bash script that counts the number of regular files
in the /etc directory, excluding directories and symbolic links.
The package also ships a manual page.
```

### Вміст (`rpm -qlp`)

```
/etc/count-files.conf
/usr/bin/count_files
/usr/share/man/man1/count_files.1.gz
```

### Встановлення, запуск, видалення

```
rpm -ivh --nosignature /out/count-files-1.0-1.fc45.noarch.rpm
count-files installed to /usr/bin/count_files
usage: count_files   (manual: man count_files)

$ count_files
======================================
Підрахунок файлів у директорії /etc
======================================

Кількість звичайних файлів: 53

(Директорії та символічні посилання не враховані)

$ rpm -e count-files
package removed
```

> **Про `--nosignature`.** Fedora 45 за замовчуванням перевіряє підпис пакета
> (`%_pkgverify_level signature`), а пакет у лабораторній не підписаний GPG-ключем.
> Тому для встановлення використано `--nosignature`. У реальному репозиторії
> пакет підписують ключем (`rpm --addsign`) — це виходить за межі лабораторної.

Повний лог збірки та перевірки: [`docs/logs/lab04-rpm.txt`](logs/lab04-rpm.txt).

## 6. Відповіді на контрольні питання

**1. Що таке spec-файл і які секції він містить?**
Це текстовий файл-інструкція для `rpmbuild`. Секції: преамбула (Name, Version,
Release, Summary, License, Requires, BuildArch), `%description`, `%prep`
(розпакування джерел), `%build` (компіляція), `%install` (копіювання у
`%{buildroot}`), `%files` (список файлів пакета), `%changelog`, а також
необов'язкові скрипти `%pre`, `%post`, `%preun`, `%postun`.

**2. Для чого використовується директива `BuildArch: noarch`?**
Позначає, що пакет не містить машинного коду і працює на будь-якій архітектурі.
RPM кладе його в `RPMS/noarch/`, і один такий пакет обслуговує x86_64, aarch64 тощо.

**3. Як вказати залежності пакета?**
Директивами `Requires: пакет` (або `Requires(pre):`, `Requires(post):` для
конкретних фаз). При збірці RPM автоматично додає залежності від інтерпретатора
(`#!/bin/bash` → `Requires: /usr/bin/bash`).

**4. Що означає макрос `%{_bindir}`?**
Шлях до директорії виконуваних файлів для користувачів — на Fedora це `/usr/bin`
(на старих системах міг бути `/usr/local/bin`). Використання макросів робить
spec-файл переносимим між дистрибутивами.

**5. Яка різниця між `rpm -i` та `rpm -U`?**
`-i` (install) встановлює пакет і завершується помилкою, якщо такий уже
встановлений. `-U` (upgrade) встановлює нову версію або оновлює наявну,
зберігаючи конфігурацію та коректно обробляючи заміну файлів.

## 7. Завдання для самостійної роботи

| Пункт | Статус |
|-------|--------|
| 1. Додати man-сторінку | ✅ `packaging/man/count_files.1` → `/usr/share/man/man1/` |
| 2. Створити конфігураційний файл | ✅ `packaging/count-files.conf` → `%config(noreplace) /etc/count-files.conf` (`TARGET_DIR=/etc`) |
| 3. Скрипти `%pre` / `%post` | ✅ `%post` з інформуванням користувача |
| 4. Версія 2.0 з новими функціями | ✅ функціонал реалізовано в `count_files_ext.sh` |
