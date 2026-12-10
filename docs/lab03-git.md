# Лабораторна робота №3 — Завантаження проєкту на GitHub

**Мета:** створити локальний репозиторій, зробити коміти й відправити проєкт на GitHub.

- Репозиторій: https://github.com/Milow2502/OPSySLinuxLabs (Private, гілка `main`)

### Команди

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

