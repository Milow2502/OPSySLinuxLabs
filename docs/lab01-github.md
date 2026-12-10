# Лабораторна робота №1 — Реєстрація облікового запису на GitHub

**Мета:** створити акаунт GitHub, згенерувати SSH-ключ і налаштувати Git.

## Що зроблено

- Акаунт: `Milow2502`, https://github.com/Milow2502, увімкнено 2FA.
- SSH-ключ згенеровано на сервері:

```bash
ssh-keygen -t ed25519 -C "milow25022006@gmail.com" -f ~/.ssh/id_ed25519 -N ""
chmod 700 ~/.ssh && chmod 600 ~/.ssh/id_ed25519
```

Fingerprint: `SHA256:t3J0nYwGxlmHsVoBAME4p+6MHpis43saVu30lZFyzBA`

Публічний ключ додано в GitHub (Settings → SSH and GPG keys).

```bash
$ ssh -T git@github.com
Hi Milow2502! You've successfully authenticated, but GitHub does not provide shell access.
```

- Git налаштовано:

```bash
git config --global user.name "Serhiienko Oleksii Pi-242"
git config --global user.email "milow25022006@gmail.com"
```


- Репозиторій створено: `Milow2502/OPSySLinuxLabs`
- `README.md` додано
- 2FA увімкнено
- GitHub Actions реалізовано в лаб. №6
