# Лабораторна робота №3 — Завантаження проєкту на GitHub

**Мета:** створити локальний репозиторій, зробити коміти й відправити проєкт на GitHub.
**Дата:** 2026-12-04

- Репозиторій: https://github.com/Milow2502/OPSySLinuxLabs (Private, гілка `main`)
- Створено без початкових файлів, `README.md`/`.gitignore`/`LICENSE` додано локально

## Команди

```bash
mkdir -p ~/labs/OPSySLinuxLabs && cd ~/labs/OPSySLinuxLabs
git init
git add .
git commit -m "Initial commit: add count_files script"
git branch -M main
git remote add origin git@github.com:Milow2502/OPSySLinuxLabs.git
git push -u origin main
```

Перший коміт: `ef87349`. У `.gitignore` одразу виключено збірки (`build/`, `dist/`, `*.deb`, `*.rpm`), тимчасові файли, IDE та секрети (`.env`, `jenkins/secrets/`).

> На сервері тоді не працював DNS (Tailscale), тому перший push зробили з робочої станції, а історію перенесли через `git bundle` — хеші комітів ті самі. Оновлення 2026-12-10: remote по SSH налаштовано на сервері, `git push origin main` з сервера працює.

## Контрольні питання

1. **Staging area** — проміжний індекс між робочою директорією і комітом; `git add` кладе туди файли, `git commit` фіксує саме індекс.
2. **`git add` vs `git commit`** — add готує зміни, commit створює знімок з хешем, автором і датою.
3. **`.gitignore`** — шаблони файлів, які Git не трекає: збірки, артефакти, секрети.
4. **Прапор `-u`** — `--set-upstream`: прив’язує локальну гілку до віддаленої, далі `git push/pull` без параметрів.
5. **Історія** — `git log`, компактно: `git log --oneline`.

## Самостійна робота

- Другий коміт створено, гілка `feature/lab02-ext` злита в `main` (merge-коміт `720d4b3`)
- `git diff` / `git diff --staged` / `git show` — перевірено
- GitHub Actions зроблено в лаб. №6
