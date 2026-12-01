# Getting started

[← Documentation](README.md)

This page takes a repository from nothing to a working deploy. For a PHP app, read it first and then [Backend code (PHP)](backend-php.md).

## Usage (customer repository)

Add a workflow that references this repo (pin a **tag** such as `@v2` in production instead of `@main`):

```yaml
name: Deploy static site

on:
  push:
    branches: [main]

permissions:
  contents: read
  actions: write

jobs:
  deploy-site:
    uses: edenia/crservers-deploy/.github/workflows/deploy.yml@v2
    secrets:
      FTP_HOST: ${{ secrets.FTP_HOST }}
      FTP_USER: ${{ secrets.FTP_USER }}
      FTP_PASSWORD: ${{ secrets.FTP_PASSWORD }}
      FTP_REMOTE_PATH: ${{ secrets.FTP_REMOTE_PATH }}
    with:
      site_url: ${{ vars.SITE_URL }}
```

Configure **Settings → Secrets and variables → Actions**:

- **Secrets** (required): `FTP_HOST`, `FTP_USER`, `FTP_PASSWORD`, `FTP_REMOTE_PATH`. Use a **separate FTP account just for deploys**, jailed to the site folder (SiteWorx → FTP Accounts → add, with that folder as its home), not the account's main FTP login. Then `FTP_REMOTE_PATH` is `/`, and a leaked GitHub secret can only touch that folder.
- **Variables** (optional): `SITE_URL` — public URL such as `https://dev.example.com/` (not sensitive; shown in the deploy job summary)

Because this reusable workflow lives in **another** repository, the caller **cannot** use `secrets: inherit`. Map each secret under `secrets:` as shown above (same names on both sides).

### Required repository secrets

| Secret | Description |
|--------|-------------|
| `FTP_HOST` | crservers FTP/FTPS hostname — see [FTPS hostname and certificate](#ftps-hostname-and-certificate) below before assuming this is `ftp.customerdomain.com` |
| `FTP_USER` | FTP username |
| `FTP_PASSWORD` | FTP password |
| `FTP_REMOTE_PATH` | Remote directory **relative to the FTP account's jail root** — **must end with `/`**, and must **not** start with `./` (see [InterWorx paths](ftp-paths.md#interworx--crservers-ftp-paths) below; e.g. `example.com/html/`, or `/` if the FTP account is already scoped directly to the deploy folder) |

### FTPS hostname and certificate

On shared InterWorx nodes, **ProFTPd serves a single TLS certificate for the whole node** (CN matching the node's own hostname, e.g. `nodeXX.crservers.com`), not a per-domain certificate. If `FTP_HOST` is set to the customer's domain (`ftp.customerdomain.com`) or a `mail.` subdomain, FTPS certificate verification can fail or the TLS handshake can behave unpredictably depending on SNI support, even though plain FTP or an FTPS client with relaxed verification would connect fine.

**Use the node's own hostname as `FTP_HOST`** (e.g. `iwx41.crservers.com`) unless you've confirmed the customer's domain is included as a SAN on that node's certificate. Confirm with:

```bash
echo | openssl s_client -connect NODE_HOSTNAME:21 -starttls ftp -servername NODE_HOSTNAME 2>/dev/null \
  | openssl x509 -noout -subject -ext subjectAltName
```

If the customer's FTP account is jailed correctly, this has no effect on where files land — `FTP_REMOTE_PATH` (relative to the jail root) still controls that independently of which hostname you connect to.

### Optional repository variable

| Variable | Description |
|----------|-------------|
| `SITE_URL` | Pass as `site_url` input (`vars.SITE_URL` in the caller). Used only for the workflow summary link text — **FTP deploy does not require it**. |

### Manual runs (dry run / clean deploy)

Add `workflow_dispatch` and forward booleans using string comparisons (`github.event.inputs` values are strings):

```yaml
on:
  workflow_dispatch:
    inputs:
      dry_run:
        type: boolean
        default: false
      clean_deploy:
        type: boolean
        default: false

jobs:
  deploy-site:
    uses: edenia/crservers-deploy/.github/workflows/deploy.yml@v2
    secrets:
      FTP_HOST: ${{ secrets.FTP_HOST }}
      FTP_USER: ${{ secrets.FTP_USER }}
      FTP_PASSWORD: ${{ secrets.FTP_PASSWORD }}
      FTP_REMOTE_PATH: ${{ secrets.FTP_REMOTE_PATH }}
    with:
      dry_run: ${{ github.event.inputs.dry_run == 'true' }}
      clean_deploy: ${{ github.event.inputs.clean_deploy == 'true' }}
      site_url: ${{ vars.SITE_URL }}
```

On `push`, those comparisons are false because the inputs are absent.

### Verbose logging for a real deploy

`dry_run: true` always logs verbosely, but that skips the actual upload. To get a full FTP command/response transcript on a **real** deploy (e.g. to correlate a failure against server-side FTP/TLS logs), set `ftp_log_level: verbose` and leave `dry_run` at its default (`false`):

```yaml
    with:
      ftp_log_level: verbose
      site_url: ${{ vars.SITE_URL }}
```

Available starting with the `ftp_log_level` input (not present in workflow revisions before it was added — pin a tag that includes it). Revert to the default (or omit the input) once you have the log you need, since verbose logging prints the full FTP transcript on every run.
> [!NOTE]
> Customer repos should set **`packageManager`** in `package.json` (for example `"packageManager": "pnpm@9.15.9"`). `pnpm/action-setup` reads that field and no separate pnpm version is passed from the workflow (avoids mismatch with a pinned major in CI).

## New site checklist (customer repo)

Use this when onboarding a new static or Next.js customer repository.

1. **Next.js static export** — in `next.config` (or `next.config.mjs`):
   - `output: 'export'`
   - `images: { unoptimized: true }` if the app uses `next/image`
2. **`package.json`** — `packageManager` (matches `pnpm-lock.yaml`), `verify:static-out` (e.g. `test -f out/index.html`)
3. **`public/.htaccess`** — Apache rules for shared hosting (see [below](htaccess.md#recommended-publichtaccess-next-static-export))
4. **Caller workflow** — `.github/workflows/deploy.yml` calling `edenia/crservers-deploy/.../deploy.yml@v2` with FTP secrets mapped explicitly
5. **GitHub Actions** — secrets `FTP_*`; optional variable `SITE_URL` (public URL for deploy summaries only)
6. **First deploy** — run workflow with **dry_run** once, then production; confirm the live site (not only a green Actions run)
7. **Optional contact form** — copy **`static-site-contact/`** into `public/` (or pre-provision on the server), configure SMTP per **`USERS-EASY-START.md`**

## What runs where

- **GitHub Actions:** Node runs only on the **runner** to install dependencies, run `next build`, and upload `out/` over FTP. Official actions are pinned to **v5+** / **FTP-Deploy v4.4+** so they use the **Node 24** action runtime (avoids the Node 20 deprecation on GitHub-hosted runners).
- **Safety checks** run on the runner before the upload: see [What `backend: true` adds](backend-php.md#what-backend-true-adds) (they apply to every deploy).
- **crservers (production):** Only the **static files** under your `FTP_REMOTE_PATH` are needed — typically **Apache** serves `index.html`, assets, and `.htaccess`. **You do not need Node.js on the hosting account** for this setup.
