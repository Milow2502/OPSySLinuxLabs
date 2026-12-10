# Лабораторна робота №4 — RPM-пакет

**Мета:** зібрати RPM-пакет зі скриптом `count_files`.

Збірка — у контейнері Fedora, бо хост — Ubuntu: відтворювано і без змін у системі хоста.

### Файли

```
packaging/rpm/count-files.spec   # spec пакета
packaging/rpm/build-rpm.sh       # збірка в контейнері -> dist/rpm/
packaging/count-files.conf       # конфіг -> /etc/count-files.conf
packaging/man/count_files.1      # man-сторінка
```

### Spec (основне)

```
Name: count-files, Version: 1.0, Release: 1%{?dist}, BuildArch: noarch
Requires: bash, coreutils, findutils
%install:
  install -m 755 count_files.sh -> %{_bindir}/count_files
  install -m 644 count_files.1 -> %{_mandir}/man1/
  install -m 644 count-files.conf -> %{_sysconfdir}/count-files.conf
%files: /usr/bin/count_files, man-сторінка,
        %config(noreplace) /etc/count-files.conf
%post: повідомлення про встановлення
```

`%config(noreplace)` — правки користувача в `/etc/count-files.conf` не затруться при оновленні пакета.

### Збірка і перевірка

```bash
./packaging/rpm/build-rpm.sh
docker run --rm -v "$PWD/dist/rpm:/out:ro" fedora:latest \
  bash -c 'rpm -qip /out/*.rpm; rpm -qlp /out/*.rpm'
rpm -ivh --nosignature dist/rpm/*.rpm   # пакет не підписаний GPG
count_files                            # -> 53 файли (у контейнері Fedora)
rpm -e count-files
```

Результат: `dist/rpm/count-files-1.0-1.fc45.noarch.rpm` (9,3 КБ), вміст:

```
/etc/count-files.conf
/usr/bin/count_files
/usr/share/man/man1/count_files.1.gz
```
