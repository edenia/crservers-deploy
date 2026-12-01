# Callable workflow inputs (defaults)

[← Documentation](README.md)

| Input | Default | Notes |
|-------|---------|--------|
| `node_version` | `22` | Node used for `pnpm install` / `pnpm build` on the runner |
| `package_manager` | `pnpm` | `pnpm`, `yarn` or `npm`: dependency cache, and pnpm setup for `pnpm`. Set the commands to match, e.g. `yarn install --immutable` / `yarn build` (v1.6.0+) |
| `install_command` | `pnpm install --frozen-lockfile` | Trusted maintainer input |
| `build_command` | `pnpm build` | Trusted maintainer input |
| `verify_command` | `pnpm run verify:static-out` | Skipped if `skip_verify: true` |
| `skip_verify` | `false` | |
| `artifact_name` | `static-out` | |
| `artifact_path` | `out/` | |
| `artifact_retention_days` | `7` | |
| `ftp_protocol` | `ftps` | |
| `ftp_local_dir` | `./out/` | Must end with `/` |
| `ftp_timeout_ms` | `1200000` | |
| `deploy_timeout_minutes` | `90` | Time limit for the deploy job, 20 to 360 (GitHub's maximum). See [Large deploys](large-deploys.md#large-deploys) |
| `ftp_log_level` | `standard` | FTP-Deploy-Action log verbosity for real deploys - `minimal`\|`standard`\|`verbose`. Set to `verbose` to get the full FTP command/response transcript for a real (non-dry-run) deploy, e.g. to correlate against server-side FTP logs. `dry_run: true` always forces `verbose` regardless of this input. |
| `dry_run` | `false` | FTP no-op |
| `clean_deploy` | `false` | Wipes remote `FTP_REMOTE_PATH` |
| `site_url` | *(empty)* | Pass `vars.SITE_URL` from caller for summary |
| `backend` | `false` | Strict mode for server code: secret-scan findings and Composer advisories fail the deploy; `clean_deploy` is refused. See [Backend code (PHP)](backend-php.md#backend-code-php) |
| `environment` | *(empty)* | GitHub environment for the deploy job (`production`, `staging`): required reviewers, branch rules, environment secrets |
| `protected_paths` | *(empty)* | One glob per line, relative to `FTP_REMOTE_PATH`, never uploaded or deleted (e.g. `uploads/**`). `private/**` and `.env` files are always protected |
| `allow_files` | *(empty)* | Exact paths (relative to `artifact_path`) the server-only file check accepts |
| `ftp_security` | `strict` | `strict` verifies the FTPS certificate; `loose` skips it (warning) |
