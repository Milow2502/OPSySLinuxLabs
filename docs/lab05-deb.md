# Лабораторна робота №5 — DEB-пакет

**Мета:** зібрати DEB-пакет зі скриптом `count_files`.
**Дата:** 2026-12-04, збірка в контейнері `ubuntu:latest`

## Файли

```
packaging/deb/build-deb.sh      # збірка в контейнері -> dist/deb/
packaging/deb/debian/control    # метадані, залежить від debhelper-compat (= 13)
packaging/deb/debian/rules      # мінімальний: dh $@
packaging/deb/debian/install    # що і куди ставити
packaging/deb/debian/changelog, copyright (DEP-5)
packaging/deb/debian/postinst, prerm
packaging/count-files.conf      # конфіг -> /etc/count-files.conf
packaging/man/count_files.1
```

`debian/install`:

```
count_files usr/bin/
packaging/man/count_files.1 usr/share/man/man1/
packaging/count-files.conf etc/
```

Файл у `/etc/` debhelper сам позначає conffile — правки користувача зберігаються при оновленні.

Версія — native `1.0` (без `-1` ревізії, інакше `dpkg-buildpackage` падає на native-пакетах).

## Збірка і перевірка

```bash
./packaging/deb/build-deb.sh
docker run --rm -v "$PWD/dist/deb:/out:ro" ubuntu:latest \
  bash -c 'dpkg -I /out/*.deb; dpkg -c /out/*.deb'
dpkg -i dist/deb/count-files_1.0_all.deb
count_files        # -> 42 файли (у контейнері Ubuntu)
dpkg -r count-files
```

Результат: `dist/deb/count-files_1.0_all.deb` (3,8 КБ). Усередині:

```
./etc/count-files.conf
./usr/bin/count_files
./usr/share/doc/count-files/{changelog.gz,copyright}
./usr/share/man/man1/count_files.1.gz
```

У control-архіві також `conffiles`, `postinst`, `prerm` — повідомлення при встановленні/видаленні.

## RPM vs DEB (коротко)

- Збірка: `rpmbuild` + один spec vs `dpkg-buildpackage` + папка `debian/`
- Залежності: `Requires:` vs `Depends:`
- Установка/видалення: `rpm -ivh`/`rpm -e` vs `dpkg -i`/`dpkg -r`
- Без архітектури: `BuildArch: noarch` vs `Architecture: all`

## Контрольні питання

1. **Структура DEB** — `ar`-архів: `debian-binary`, `control.tar.*` (control, md5sums, скрипти), `data.tar.*` (файли).
2. **`debian/control`** — метадані source- і binary-пакетів, залежності для `dpkg`/`apt`.
3. **debhelper** — набір `dh_*`: установка файлів, стиснення man, md5sums; викликається через `dh $@` у `rules`.
4. **Залежності** — `Depends:` у control (можна з версією, напр. `bash (>= 5.0)`), для збірки — `Build-Depends:`.
5. **`dpkg` vs `apt`** — dpkg працює лише з локальними файлами, apt сам тягне пакети і залежності з репозиторіїв.

## Самостійна робота

- Конфіг ✅ `/etc/count-files.conf`
- `postinst`/`prerm` ✅
- Порівняння RPM/DEB ✅ (вище)
- PPA на Launchpad — не робив (треба окремий акаунт)
