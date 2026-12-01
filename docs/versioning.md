# Versioning

[← Documentation](README.md)

Customers pin the major tag **`v2`**. To release, tag the commit (`vX.Y.Z`) and move `v2` to it, after checking that existing inputs and secrets still work (no breaking changes within a major). Then publish a GitHub release on the new tag, marked as latest, with short notes that say what changed for a site (`gh release create vX.Y.Z --verify-tag --latest --notes-file …`); the notes are public, so they name no customer. Current: `v2` = `v2.2.2` (contact form: `contact.php` deletes stale rate-limit files, and `v2.2.2` fixes a `v2.2.1` cleanup pass that could run again on every submission when it ran out of time; the deploy workflow is the same as `v2.1.0`).

**`v1` stays at `v1.4.0`** (repo then named `crservers-static-deploy`, workflow `deploy-static-site.yml`) and won't move: v1.5.0–v1.6.0 changed defaults that can stop a deploy that worked on v1.4.0, so that work ships as **v2.0.0** instead (backend hardening, `package_manager`, hidden files such as `.htaccess` deployed again, the gitleaks download warning, and the new name).

## Upgrading from v1

1. Change the caller's `uses:` line to `edenia/crservers-deploy/.github/workflows/deploy.yml@v2`. Inputs and secrets are the same; the new inputs are optional.
2. Check the two defaults that can stop a deploy that worked on v1.4.0:
   - **FTPS certificate check is on** (`ftp_security: strict`). A caller with `FTP_HOST` set to its own domain (`ftp.example.com`) instead of the node hostname fails the TLS check. Fix: use the node hostname; or `ftp_security: loose` temporarily.
   - **The server-only file check blocks** `.env`, keys, dumps, backups, `private/` and config files with literal passwords in the build output. Those files were being published, so failing is intended; `allow_files` covers false positives.
3. Hidden files in the build output (`.htaccess`, `.well-known/`) are uploaded again.
4. If branch protection requires the deploy check by name, update it: the jobs are now "CR Servers Deploy — build" and "CR Servers Deploy — deploy (FTPS)".

## Earlier name

Until 2026-10-25 this project was **CR Servers Static Deploy** (`edenia/crservers-static-deploy`). GitHub redirects the old repository name.
