# CR Servers Deploy

> Formerly **CR Servers Static Deploy** in the repo `edenia/crservers-static-deploy` (renamed 2026-10-25: it now deploys PHP apps too). GitHub redirects the old repo name, and `v1` still points at v1.4.0 with the old workflow file `deploy-static-site.yml`, so existing `@v1` callers keep working. New setups use `edenia/crservers-deploy/.github/workflows/deploy.yml@v2`; see [Upgrading from v1](docs/versioning.md#upgrading-from-v1). The deploy marker keeps `tool: "crservers-static-deploy"` (AI Connect matches it).

**CR Servers Deploy** publishes a website kept in GitHub to CR Servers shared hosting. It is also **the preferred way to deploy server code (PHP apps)** to CR Servers: see [Backend code (PHP)](docs/backend-php.md#backend-code-php). A reusable GitHub Actions workflow builds a static export (for example Next.js `output: "export"`) and uploads it over **FTPS** with [SamKirkland/FTP-Deploy-Action](https://github.com/SamKirkland/FTP-Deploy-Action). The repo also holds the **contact form bundle** (`static-site-contact/`) for static sites that need to send mail.

Maintained by **Edenia** for CR Servers hosting. Customer repos stay thin: they call this workflow and supply the FTP secrets.

**Which tool for which site:**

| | CR Servers Deploy | CR Servers AI Connect |
|---|---|---|
| For | Developers whose site lives in a GitHub repo | Clients who update their site by asking ChatGPT or Claude |
| How changes arrive | A push to the repo builds and uploads the site | The assistant drafts changes, shows a preview, publishes on confirmation |
| Undo | Revert the commit and deploy again | One sentence: undo any of the last 5 publishes |
| Server code (PHP, `.htaccess`) | Allowed (trusted repo maintainers); `backend: true` adds strict checks | Refused |
| Before upload | Blocks server-only files (config with passwords, `.env`, keys, dumps, backups), scans for secrets, checks PHP syntax and Composer advisories | Refuses server code; never shows files that may hold passwords |

Use **one of them per site** (see [CR Servers Deploy and AI Connect on the same site](docs/ai-connect.md#cr-servers-deploy-and-ai-connect-on-the-same-site)). Client docs: [crservers.com/support](https://crservers.com/support).

## License

MIT (see `LICENSE`).
