# InterWorx / crservers FTP paths

[← Documentation](README.md)

On **InterWorx** shared hosting, the FTP user is usually **chrooted to the account home** (e.g. `/home/ACCOUNT/`). [FTP-Deploy-Action](https://github.com/SamKirkland/FTP-Deploy-Action) treats `FTP_REMOTE_PATH` as **relative to that FTP root**, not as an absolute path on the server.

## Use a relative path (required)

| `FTP_REMOTE_PATH` value | Result |
|-------------------------|--------|
| `example.com/html/` | Correct — files land in `/home/ACCOUNT/example.com/html/` (shared FTP account jailed to the account home) |
| `/` | Correct **only** if the FTP account itself is already jailed directly to the deploy folder (e.g. a dedicated restricted FTP account created for CI, chrooted straight to `.../html/dev/`) — there is nothing left to descend into, so `/` is the whole answer |
| `./` | **Do not use** — looks equivalent to `/` but is not: FTP-Deploy-Action's underlying client walks the path segment by segment and tries to `MKD` a literal `.` directory, which InterWorx/ProFTPd correctly rejects with `550` since `.` already exists. The workflow auto-normalizes `./` → `/` and emits an `::warning::` annotation on the run, but fix the secret directly to remove the warning |
| `/home/ACCOUNT/example.com/html/` | Wrong — uploads often go outside the tree you see over SSH; Actions may still succeed |
| `/home/ACCOUNT/html/` | Wrong for the primary domain — often the account default “Test Page”, not the domain vhost |

**Rule:** Set `FTP_REMOTE_PATH` to the domain’s web root **relative to the FTP account's own jail root**, with a trailing slash and no leading `./`. Confirm in **SiteWorx** (domain → home / document root) or on the server:

```bash
# SSH (paths on disk)
ls /home/ACCOUNT/DOMAIN/html/

# After a successful deploy you should see at least:
#   index.html  _next/  .htaccess
```

## Typical layout (primary domain)

```text
/home/ACCOUNT/                 ← FTP login root
├── html/                      ← account default page (crservers “Test Page”) — usually NOT the live domain
└── DOMAIN/                    ← e.g. example.com/
    ├── html/                  ← document root for https://DOMAIN/  ← deploy here
    └── iworx-backup/
```

Some accounts use `domains/DOMAIN/html/` instead of `DOMAIN/html/`. Always take the path from SiteWorx or `ls` on the server, then express it **relative to `/home/ACCOUNT/`** in the secret.
