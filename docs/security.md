# Security

[← Documentation](README.md)

- **FTPS only, certificate verified.** The default is `ftps` with `ftp_security: strict` (before v1.5.0 the certificate wasn't checked). `ftp` sends the password unencrypted, logs a warning, and will be refused in a future major version. Use the node hostname as `FTP_HOST` (see [FTPS hostname and certificate](getting-started.md#ftps-hostname-and-certificate)).
- **Private sync state.** FTP-Deploy-Action keeps a list of every deployed file with its hash on the server. Since v2.0.2 it's named `.htcrservers-deploy-state.json`, which Apache never serves; the first v2.0.2 deploy moves an existing public `.ftp-deploy-sync-state.json` to the new name (no full re-upload) and deletes it. Dry runs don't touch the server, so a dry run before that first real deploy shows a full upload.
- **Actions pinned by commit SHA** (Dependabot keeps them current), and gitleaks verified by SHA-256 before it runs.
- **Checks before upload:** server-only files, secret scan, PHP syntax, Composer advisories (see [Backend code (PHP)](backend-php.md#backend-code-php)).
- **Environments:** run the deploy job in a GitHub environment with required reviewers and environment-scoped FTP secrets (`environment` input).
- **A deploy-only FTP account** jailed to the site folder (see [Required repository secrets](getting-started.md#required-repository-secrets)).
- Do not pass untrusted user input into `install_command`, `build_command`, or `verify_command`.
- `clean_deploy` deletes the entire remote `FTP_REMOTE_PATH`; use only for intentional full resets.
- **Contact bundle files:** our nodes already answer 403 for `composer.json` / `composer.lock`. **Add this to the site's `public/.htaccess` (required when `vendor/` is in the web root):** it keeps the rest of the bundle (setup notes, install script, `vendor/`) from being served, including PHPMailer's `get_oauth_token.php` helper, which was found reachable on live sites. `contact.php` reads `vendor/` from disk, so the form keeps working. `install-on-server.sh` also deletes that helper; if `vendor/` is built in CI, delete it in `build_command` too (`rm -f out/vendor/phpmailer/phpmailer/get_oauth_token.php`):

  ```apache
  <FilesMatch "^(composer\.(json|lock)|install-on-server\.sh|smtp\.config\.example\.php|USERS-EASY-START\.md|SETUP\.md|OPERATOR\.txt)$">
    Require all denied
  </FilesMatch>
  RedirectMatch 404 ^/vendor/
  ```

## Reporting a security problem

Do not open a public issue. [Contact CR Servers](https://crservers.com/contact) directly.
