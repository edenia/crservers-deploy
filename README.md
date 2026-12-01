<p align="center">
  <a href="https://crservers.com/web-hosting">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/assets/crservers-logo-dark-bg.png">
      <img src="docs/assets/crservers-logo-light-bg.png" alt="CR Servers" width="300">
    </picture>
  </a>
</p>

<h1 align="center">CR Servers Deploy</h1>

<p align="center">
  Publish a website from GitHub to <a href="https://crservers.com/web-hosting">CR Servers web hosting</a> on every push.
</p>

<p align="center">
  <a href="https://github.com/edenia/crservers-deploy/actions/workflows/ci.yml"><img src="https://github.com/edenia/crservers-deploy/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/edenia/crservers-deploy/tags"><img src="https://img.shields.io/github/v/tag/edenia/crservers-deploy?sort=semver&label=version" alt="Latest version"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/edenia/crservers-deploy" alt="MIT license"></a>
</p>

<p align="center">
  <a href="docs/getting-started.md">Getting started</a> ·
  <a href="docs/README.md">Documentation</a> ·
  <a href="docs/troubleshooting.md">Troubleshooting</a> ·
  <a href="https://crservers.com/support/hosting/deploy-from-github">Support guide</a> ·
  <a href="https://crservers.com/es/soporte">Soporte en español</a>
</p>

---

**CR Servers Deploy** is a reusable GitHub Actions workflow. It builds your site, checks the result for files that should never be public, and uploads it to your hosting account over FTPS.

- **Static sites:** Next.js static export, or any build that produces a folder of files.
- **Server code:** PHP apps and APIs, with stricter checks (`backend: true`). See [Backend code (PHP)](docs/backend-php.md).
- **Contact forms:** a small PHP endpoint that sends mail for static sites. See [Contact forms](docs/contact-forms.md).

Your repository stays thin: one workflow file and four FTP secrets.

## Quick start

1. In your hosting control panel, create an FTP account just for deploys, with the site folder as its home. See [FTP accounts](https://crservers.com/support/hosting/ftp-accounts).
2. In your repository, under **Settings → Secrets and variables → Actions**, add `FTP_HOST`, `FTP_USER`, `FTP_PASSWORD` and `FTP_REMOTE_PATH`.
3. Add `.github/workflows/deploy.yml`:

   ```yaml
   name: Deploy site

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
   ```

4. Push to `main`. The site is built and uploaded.

The value for each secret, a dry run before the first real deploy, and the checklist for a Next.js site are in [Getting started](docs/getting-started.md).

## Backend code (PHP)

This is the preferred way to put server code (a PHP app, an API) on CR Servers hosting: the code lives in Git, every change can be reviewed, and the FTP password stays in GitHub. Add `backend: true` to the workflow and the checks below become strict.

The caller workflow, the repository setup and what to do once on the server are in the [Backend code (PHP) guide](docs/backend-php.md).

## What it checks before uploading

Every deploy runs these on the build output, before anything leaves the runner:

- **Server-only files** are blocked: `.env`, private keys, database dumps, backup copies, and config files with a password written in them.
- **Secrets** are scanned for with [gitleaks](https://github.com/gitleaks/gitleaks).
- **PHP files** are checked for syntax errors, and risky calls are flagged for review.
- **Composer packages** are checked against known security advisories.

The full table, and what `backend: true` turns from a warning into a stop, is in [Backend code (PHP)](docs/backend-php.md#what-backend-true-adds).

## Documentation

| Guide | What it covers |
|---|---|
| [Getting started](docs/getting-started.md) | The caller workflow, secrets, the FTPS hostname, manual and dry runs, new site checklist |
| [Workflow inputs](docs/inputs.md) | Every input and its default |
| [FTP paths](docs/ftp-paths.md) | What to put in `FTP_REMOTE_PATH`, and how the hosting folders are laid out |
| [Troubleshooting](docs/troubleshooting.md) | Symptoms and causes, and a workflow that traces the FTPS connection |
| [Backend code (PHP)](docs/backend-php.md) | Deploying a PHP app: strict checks, environments, protected folders |
| [Contact forms](docs/contact-forms.md) | The PHP mail endpoint for static sites, and its setup guides |
| [Recommended `.htaccess`](docs/htaccess.md) | Apache rules for a Next.js static export |
| [Large deploys](docs/large-deploys.md) | Thousands of files: batches, time limits and resuming |
| [Security](docs/security.md) | What the workflow protects, and what to set up in your repository |
| [Versioning and upgrading](docs/versioning.md) | The `v2` tag, releases, and moving from `v1` |
| [Deploy and AI Connect](docs/ai-connect.md) | Using this next to CR Servers AI Connect |
| [Maintainers](docs/maintainers.md) | Notes for the people who publish this repository |

## Deploy or AI Connect?

CR Servers has two ways to publish a site. Use **one of them per site**.

| | CR Servers Deploy | [CR Servers AI Connect](https://crservers.com/ai-connect) |
|---|---|---|
| For | Developers whose site lives in a GitHub repo | Clients who update their site by asking ChatGPT or Claude |
| How changes arrive | A push to the repo builds and uploads the site | The assistant drafts changes, shows a preview, publishes on confirmation |
| Undo | Revert the commit and deploy again | One sentence: undo any of the last 5 publishes |
| Server code (PHP, `.htaccess`) | Allowed (trusted repo maintainers); `backend: true` adds strict checks | Refused |
| Before upload | Blocks server-only files (config with passwords, `.env`, keys, dumps, backups), scans for secrets, checks PHP syntax and Composer advisories | Refuses server code; never shows files that may hold passwords |

More in [Deploy and AI Connect on the same site](docs/ai-connect.md).

## Versions

Pin the major tag: `@v2`. It moves to each compatible release, so you get fixes without editing your workflow. What changed in each version is on the [releases page](https://github.com/edenia/crservers-deploy/releases). Callers still on `@v1` keep working; see [Upgrading from v1](docs/versioning.md#upgrading-from-v1).

## Help

- **Hosting customers:** [crservers.com/support](https://crservers.com/support) has step-by-step guides, including [Deploy from GitHub](https://crservers.com/support/hosting/deploy-from-github) and [Contact form for static sites](https://crservers.com/support/hosting/contact-form-static-sites). For anything on your account, [contact CR Servers](https://crservers.com/contact).
- **A bug or an idea for this workflow:** open an [issue](https://github.com/edenia/crservers-deploy/issues). Leave passwords and customer data out of it.
- **A security problem:** do not open a public issue; [contact CR Servers](https://crservers.com/contact) directly.

## License and credits

MIT (see [`LICENSE`](LICENSE)). The CR Servers name and logo are trademarks of their owner and are not covered by that license.

The upload uses [SamKirkland/FTP-Deploy-Action](https://github.com/SamKirkland/FTP-Deploy-Action). Maintained by [Edenia](https://edenia.com) for [CR Servers](https://crservers.com).
