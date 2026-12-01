# Contact forms (SMTP mail for static sites)

[← Documentation](README.md)

Static exports cannot send mail from the browser alone. For **contact / inquiry forms**, crservers hosts a small **PHP + PHPMailer** endpoint that authenticates to an **InterWorx mailbox** over SMTP.

| Piece | Location |
|-------|----------|
| Canonical bundle | [**`static-site-contact/`**](../static-site-contact/) in this repo |
| Edenia ops (rsync / pre-provision) | [**`static-site-contact/README-EDENIA-OPS.md`**](../static-site-contact/README-EDENIA-OPS.md) |
| Customer setup | [**`static-site-contact/USERS-EASY-START.md`**](../static-site-contact/USERS-EASY-START.md) → `install-on-server.sh`, then **`../private/smtp.config.php`** (or env vars) |
| Front-end contract / v0 prompt | [**`static-site-contact/V0-FORM-PROMPT.md`**](../static-site-contact/V0-FORM-PROMPT.md), [**`OPERATOR.txt`**](../static-site-contact/OPERATOR.txt) |

**Deploy with the static site:** copy `contact.php`, `composer.json`, and `composer.lock` into the app’s **`public/`** so `pnpm build` places them in **`out/`** and the [FTP workflow](getting-started.md#usage-customer-repository) uploads them to the domain `html/` (see [InterWorx paths](ftp-paths.md#interworx--crservers-ftp-paths)). On the server, run **`composer install --no-dev`** once in that directory (or use **`install-on-server.sh`** after Edenia pre-copies the bundle).

**Secrets:** never commit SMTP passwords. Use **`~/private/smtp.config.php`** and/or hosting env vars (`SMTP_HOST`, `SMTP_USER`, `SMTP_PASSWORD`, `MAIL_TO`, optional `TURNSTILE_SECRET`). Optional **Cloudflare Turnstile** for public forms.

**Visitor data:** each email carries the visitor's IP and browser unless the site's config sets `'include_client_details' => false` (since `v2.2.0`). For the per-IP rate limit, `contact.php` keeps one small file per visitor in `.rate-limit/` next to it: the name has a SHA-256 hash of the IP, the content only timestamps. Since `v2.2.1` it deletes files not written to for an hour, when a later submission passes the honeypot check (at most one pass every 10 minutes, 2000 files per pass). A form that gets no such submission cleans nothing, so a site that needs the files gone by a deadline still needs a scheduled job. Customer-facing description: [Contact form for static sites](https://crservers.com/support/hosting/contact-form-static-sites).

Customer repos may mirror the bundle under **`utils/contact-form/`**; treat **`static-site-contact/`** here as the source of truth (`CANONICAL-SOURCE.txt`).

The full first-time setup, with DNS and spam protection, is in [`SETUP.md`](../static-site-contact/SETUP.md).
