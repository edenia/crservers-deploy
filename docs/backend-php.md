# Backend code (PHP)

[← Documentation](README.md)

CR Servers Deploy is the preferred way to put server code (a PHP app, an API) on CR Servers hosting. AI Connect stays static-only on purpose. Code lives in Git, every change can be reviewed, and the FTP password stays in GitHub.

## Caller workflow

```yaml
name: Deploy app

on:
  push:
    branches: [main]
  workflow_dispatch:

permissions:
  contents: read
  actions: write

jobs:
  deploy:
    uses: edenia/crservers-deploy/.github/workflows/deploy.yml@v2
    secrets:
      FTP_HOST: ${{ secrets.FTP_HOST }}
      FTP_USER: ${{ secrets.FTP_USER }}
      FTP_PASSWORD: ${{ secrets.FTP_PASSWORD }}
      FTP_REMOTE_PATH: ${{ secrets.FTP_REMOTE_PATH }}
    with:
      backend: true
      environment: production
      install_command: "composer install --no-dev --no-interaction --classmap-authoritative"
      build_command: "mkdir -p out && cp -R public/. out/ && cp -R vendor out/"
      skip_verify: true
      protected_paths: |
        uploads/**
        logs/**
```

Adapt `install_command` and `build_command` to the app: the point is that `out/` holds exactly what the server needs, with `vendor/` built in CI so the server runs the versions that were audited. If `vendor/` sits inside the web root, block it from the web with `RedirectMatch 404 ^/vendor/` in the app's `.htaccess`; PHP still reads it from disk.

## What `backend: true` adds

Every deploy, static or backend, runs these checks on the build output **before** it is stored as an artifact, so blocked files never leave the runner:

| Check | Static site | `backend: true` |
|---|---|---|
| Server-only files: `.env`, private keys, `.git` data, DB dumps, backup copies (`.bak`, `.old`, `~`), credential files, anything in `private/`, `secret(s)/`, `credentials/`, and config files (`wp-config.php`, `config.php`, `settings.php`, …) **with a password, key or token written in them** | Blocks | Blocks |
| Secret scan ([gitleaks](https://github.com/gitleaks/gitleaks) 8.30.1, checksum-verified) | Warns (built JS often carries public API keys); if gitleaks can't be downloaded, the deploy goes on with a warning | Blocks, also when gitleaks can't be downloaded |
| PHP syntax (`php -l`, outside `vendor/`) | Blocks | Blocks |
| Risky PHP calls (`eval`, `exec`, `shell_exec`, `system`, includes of request input, …) | Warns for review | Warns for review |
| Composer advisories (`composer audit` on each `composer.lock` in the repo or the upload) | Warns | Blocks |
| `clean_deploy` | Allowed | Refused (it would delete uploads and server-only config) |

Third-party code in `vendor/` and `node_modules/` is skipped by the file check and the secret scan (packages ship files like `cacert.pem` or test `.sql` files); the Composer audit covers it. Placeholder copies such as `config.example.php` or `.env.example` pass. If a finding is public by design, add its fingerprint to `.gitleaksignore` at the repo root (the annotation shows it); a repo with its own `.gitleaks.toml` replaces the built-in config, so extend the defaults and allowlist `vendor/` there; for a file the name check gets wrong, list it in `allow_files` and say why in the workflow.

## Set up the repository

1. **A deploy-only FTP account** jailed to the app folder (see [Required repository secrets](getting-started.md#required-repository-secrets)).
2. **Environments** (Settings → Environments): `production` with **required reviewers** and **Deployment branches: main only**; put the four FTP secrets there as environment secrets, not repository secrets, so a branch or a workflow without the environment can't read them. Optionally `staging`, whose `FTP_REMOTE_PATH` points at a test copy of the app, deployed first.
3. **Triggers:** `push` to `main` and `workflow_dispatch` only. Never `pull_request_target`, and never pass PR titles, branch names or other user input into `install_command` / `build_command`.
4. **Branch protection on `main`:** require a pull request review, so no code reaches the server unreviewed.
5. **Keep secrets on the server:** config with passwords goes in `~/private/` (outside the web root), or in environment variables, and the app reads it from there. The deploy never uploads `private/**` or `.env` files and never deletes them.
6. **Protect what the app writes:** list upload, log and cache folders in `protected_paths`, so a deploy never deletes them.

## On the server (once, with CR Servers support)

- Upload folders must not run PHP. In each upload folder's `.htaccess`:

  ```apache
  <FilesMatch "\.(php|phtml|phar|php\d)$">
    Require all denied
  </FilesMatch>
  Options -Indexes
  ```

- Database creation, migrations and install scripts (`install.php`) are not part of the deploy. Run them once by hand, or ask CR Servers support.

## What it doesn't do

- **No atomic switch:** FTP uploads file by file, so for a few seconds the app can be half old, half new. Deploys never cancel each other mid-upload (a newer run waits).
- **No database changes.** Make schema changes backward compatible, or put the app in maintenance mode while they run.
- **Undo** is `git revert` and deploy again.
