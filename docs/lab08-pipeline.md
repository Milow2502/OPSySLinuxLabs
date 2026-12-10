# Лабораторна робота №8. Jenkins Pipeline для збірки пакетів

**Дисципліна:** Системне програмування та адміністрування операційних систем
**Виконав:** Сергієнко Олексій, група ПІ-242
**Дата виконання:** 04.12.2026

---

## 1. Мета роботи

Створити декларативний Jenkins Pipeline, який з коду репозиторію автоматично
перевіряє скрипти, збирає RPM- і DEB-пакети, перевіряє їх вміст і зберігає
готові артефакти.

---

## 2. Схема пайплайна

```
Checkout ──▶ Lint ──▶ Test Script ──▶ Build RPM ──▶ Build DEB ──▶ Verify Packages
                                                                       │
                                                        archiveArtifacts + cleanWs
```

| Stage | Що робить |
|-------|-----------|
| **Checkout** | клонує репозиторій з GitHub за deploy-key, показує вміст |
| **Lint** | `bash -n` + `shellcheck` для всіх чотирьох скриптів |
| **Test Script** | запускає `count_files.sh` та `count_files_ext.sh` |
| **Build RPM** | готує `rpmbuild`-дерево, збирає `count-files-1.0-1.noarch.rpm`, показує `rpm -qip` |
| **Build DEB** | збирає `count-files_1.0_all.deb` через `dpkg-buildpackage`, показує `dpkg -I` |
| **Verify Packages** | `ls`, `rpm -qlp`, `dpkg -c` — перевірка вмісту обох пакетів |
| **Test RPM Installation** | у контейнері `fedora`: `rpm -ivh`, перевірка `/usr/bin/count_files` і `/etc/count-files.conf`, запуск `count_files`, видалення пакета |
| **Test DEB Installation** | у контейнері `ubuntu`: `dpkg -i`, перевірка файлів, запуск `count_files`, видалення пакета |
| **Post** | архівує `dist/**/*.rpm` і `dist/**/*.deb`, очищає workspace |

Install-тести виконуються через `docker run` на агенті (сокет Docker
монтується з хоста): кожен пакет ставиться у чистий контейнер свого
дистрибутива, встановлений `count_files` запускається, після чого пакет
видаляється. Так пайплайн доводить не лише збірку, а й працездатність
готових пакетів.

Пайплайн виконується на агенті `agent-1` (мітка `linux`), має таймаут
20 хвилин, зберігає останні 10 збірок і друкує таймстемпи в лог.

---

## 3. Jenkinsfile

Основні директиви:

```groovy
pipeline {
    agent { label 'linux' }

    options {
        timestamps()
        buildDiscarder(logRotator(numToKeepStr: '10'))
        timeout(time: 20, unit: 'MINUTES')
    }

    environment {
        PACKAGE_NAME    = 'count-files'
        PACKAGE_VERSION = '1.0'
    }
    ...
}
```

Збірка RPM (фрагмент):

```groovy
stage('Build RPM') {
    steps {
        sh '''
            rm -rf "$HOME/rpmbuild"
            mkdir -p "$HOME/rpmbuild/BUILD" \
                     "$HOME/rpmbuild/RPMS/noarch" \
                     "$HOME/rpmbuild/SOURCES" \
                     "$HOME/rpmbuild/SPECS" \
                     "$HOME/rpmbuild/SRPMS"

            mkdir -p "$HOME/rpmbuild/SOURCES/${PACKAGE_NAME}-${PACKAGE_VERSION}"
            cp count_files.sh packaging/count-files.conf \
               packaging/man/count_files.1 \
               "$HOME/rpmbuild/SOURCES/${PACKAGE_NAME}-${PACKAGE_VERSION}/"

            tar -C "$HOME/rpmbuild/SOURCES" -czf \
                "$HOME/rpmbuild/SOURCES/${PACKAGE_NAME}-${PACKAGE_VERSION}.tar.gz" \
                "${PACKAGE_NAME}-${PACKAGE_VERSION}"

            cp packaging/rpm/count-files.spec "$HOME/rpmbuild/SPECS/"
            rpmbuild -ba "$HOME/rpmbuild/SPECS/count-files.spec"

            mkdir -p dist/rpm
            cp "$HOME"/rpmbuild/RPMS/noarch/*.rpm dist/rpm/
            rpm -qip dist/rpm/*.rpm
        '''
    }
}
```

Завершення пайплайна:

```groovy
post {
    success { echo 'Збірка завершена успішно' }
    failure { echo 'Збірка завершилась помилкою' }
    always {
        script {
            if (env.WORKSPACE) {
                archiveArtifacts artifacts: 'dist/**/*.rpm, dist/**/*.deb',
                                fingerprint: true,
                                allowEmptyArchive: true
                cleanWs()
            }
        }
    }
}
```

`archiveArtifacts` виконується **до** `cleanWs()` — інакше workspace
видаляється раніше, ніж артефакти потрапляють у сховище.

---

## 4. Опис job

Job `OPSySLinuxLabs` створюється з `jenkins/job/config.xml`:

- тип — **Pipeline** (`CpsScmFlowDefinition`);
- SCM — `git@github.com:Milow2502/OPSySLinuxLabs.git`;
- credential — `github-deploy-key` (read-only SSH deploy key);
- гілка — `*/main`;
- `scriptPath` — `Jenkinsfile`;
- `lightweight: true` — Jenkinsfile читається без повного клонування.

Створення/оновлення виконується скриптом:

```bash
./jenkins/create-job.sh          # створити або оновити job
./jenkins/create-job.sh --build  # + запустити збірку
```

Скрипт отримує CSRF-крамб і JSESSIONID-cookie, бо Jenkins відхиляє POST без
дійсного крамба (`403 No valid crumb was included in the request`).

---

## 5. Результати виконання

> **Оновлення 2026-12-10:** до пайплайна додано етапи
> `Test RPM Installation` і `Test DEB Installation` (встановлення пакетів
> у контейнери Fedora/Ubuntu та запуск встановленого `count_files` —
> вручну ці команди перевірено, `Jenkinsfile` пройшов валідацію Jenkins).
> Цифри нижче — збірка №8 від 04.12.2026 (без install-етапів); після
> наступного запуску Pipeline з GitHub цей розділ і
> `docs/logs/lab08-pipeline.txt` будуть оновлені новими результатами.

| Показник | Значення |
|----------|----------|
| Build | **#8** |
| Результат | **SUCCESS** |
| Тривалість | 10,981 с |
| Коміт | `a48ae52` |
| Агент | `agent-1` |
| RPM | `count-files-1.0-1.noarch.rpm` (8,2 KiB, 8406 байт) |
| DEB | `count-files_1.0_all.deb` (3,2 KiB, 3288 байт) |
| Архів | `jobs/OPSySLinuxLabs/builds/8/archive/dist/...` |

Історія збірок (перші спроби — налагодження конфігурації):

| № | Результат | Причина |
|---|-----------|---------|
| 1 | FAILURE | не було плагіна `timestamper` |
| 2–3 | ABORTED | очікування агента з неправильною міткою |
| 4 | FAILURE | на агенті був відсутній `known_hosts` |
| 5 | FAILURE | `cleanWs()` спрацював раніше за `archiveArtifacts` |
| **6–8** | **SUCCESS** | усі етапи пройдено, артефакти збережено |

Ключові рядки логу:

```
Running on agent-1 in /home/jenkins/agent/workspace/OPSySLinuxLabs
using credential github-deploy-key
Verifying host key using known hosts file
...
+ shellcheck count_files.sh count_files_ext.sh packaging/rpm/build-rpm.sh packaging/deb/build-deb.sh
...
+ ./count_files.sh
Кількість звичайних файлів: 54
+ ./count_files_ext.sh
  Звичайні файли:      54
  Директорії:          40
  Символічні посилання: 4
  Загальний розмір:    180KB (184028 байт)
...
Wrote: /home/jenkins/rpmbuild/RPMS/noarch/count-files-1.0-1.noarch.rpm
...
dpkg-deb: building package 'count-files' in '../count-files_1.0_all.deb'.
...
Archiving artifacts
Recording fingerprints
[WS-CLEANUP] done
Збірка завершена успішно
Finished: SUCCESS
```

Повний лог: [`docs/logs/lab08-pipeline.txt`](logs/lab08-pipeline.txt).

---

## 6. Проблеми та рішення

| Проблема | Рішення |
|----------|---------|
| `Invalid option type "timestamps"` | додано плагін `timestamper` в образ контролера |
| `There are no nodes with the label 'linux agent'` | мітку агента змінено на однослівну `linux` |
| `known_hosts file does not exist` на агенті | у Dockerfile агента додано `ssh-keyscan github.com` |
| `403 No valid crumb` при створенні job | крамб і cookie використовуються в межах однієї сесії |
| `No artifacts found` після успішних stage | `archiveArtifacts` перенесено в `always` перед `cleanWs()` |
| `cleanWs` падає, якщо агент не виділявся | виклик захищено перевіркою `if (env.WORKSPACE)` |
| `rpm: cannot open Packages database` | попередження: збірка виконується не від root; на результат не впливає |

---

## 7. Відповіді на контрольні питання

**1. Що таке Jenkins Pipeline?**
Це набір плагінів для опису процесу збірки як коду. Пайплайн зберігається у
`Jenkinsfile` і виконується контролером на агентах.

**2. Чим відрізняються Declarative і Scripted Pipeline?**
Declarative має строгу структуру (`pipeline`, `agent`, `stages`, `post`) і
простіший для читабельності. Scripted — це довільний Groovy-код із `node {}`,
гнучкіший, але складніший для підтримки.

**3. Що таке `Jenkinsfile` і чому його зберігають у Git?**
Це файл з описом пайплайна. Зберігання в репозиторії дає версіонування,
code review, відтворюваність і можливість змінювати CI разом з кодом.

**4. Для чого призначені директиви `agent`, `stages`, `steps`, `post`?**
`agent` — де виконувати; `stages` — послідовність етапів; `steps` — команди
всередині етапу; `post` — дії після завершення (успіх/помилка/завжди).

**5. Як працює `checkout scm`?**
Jenkins бере SCM, прив'язаний до job, і клонує/оновлює робочий простір на
агенті, використовуючи налаштовані credentials.

**6. Як захистити доступ до приватного репозиторію?**
Окремий SSH deploy-key з правами read-only, збережений як Jenkins credential;
ключ монтується в контролер як файл-секрет і не потрапляє в Git.

**7. Як зберігаються артефакти?**
`archiveArtifacts` копіює файли у `$JENKINS_HOME/jobs/<job>/builds/<n>/archive`
і робить їх доступними для завантаження; fingerprint дозволяє відстежувати
використання артефактів.

**8. Як забезпечити відтворюваність збірки?**
Фіксовані версії інструментів в образах, Jenkinsfile у Git, однакові команди
пакування, ізольований агент і чистий workspace перед кожною збіркою.

---

## 8. Статус завдань для самостійної роботи

| Завдання | Статус |
|----------|--------|
| Декларативний пайплайн у `Jenkinsfile` | ✅ виконано |
| Етапи перевірки, тестування, збірки RPM і DEB | ✅ виконано |
| Публікація артефактів | ✅ виконано |
| Запуск пайплайна з SCM за deploy-key | ✅ виконано |
| Таймаут і збереження історії збірок | ✅ виконано |
| Автоматичний запуск за webhook / cron | ⏳ не вимагалося |
| Публікація пакетів у GitHub Releases | ⏳ виконується в GitHub Actions (лабораторна №6) |
| Паралельні stage для RPM і DEB | ⏳ можливе розширення |

---

## 9. Висновок

Створено робочий декларативний пайплайн, який із чистого репозиторію на
окремому агенті проходить статичний аналіз, тестування, збірку RPM і DEB,
перевірку вмісту пакетів та архівування артефактів. Збірка №8 (фінальний
коміт `a48ae52`) завершилась успішно за 11,0 с; повторні запуски відтворювані
завдяки JCasC, фіксованим образам і `Jenkinsfile` у Git.
