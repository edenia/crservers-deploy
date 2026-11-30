<?php

/**
 * Copy to: /home/ACCOUNT/private/smtp.config.php (one level ABOVE public_html)
 * chmod 600 smtp.config.php
 *
 * Secrets: prefer environment variables (set by host or deploy) — they override
 * keys below when non-empty. Standard names:
 *
 *   SMTP_HOST, SMTP_PORT, SMTP_SECURE (tls|ssl|empty), SMTP_USER, SMTP_PASSWORD,
 *   MAIL_FROM_EMAIL, MAIL_FROM_NAME, MAIL_TO, MAIL_TO_NAME,
 *   TURNSTILE_SECRET, REDIRECT_SUCCESS_URL, DEFAULT_MAIL_SUBJECT
 *
 * InterWorx: create a mailbox (e.g. forms@yourdomain.com), SMTP to mail.domain
 * (or host docs), port 587 + tls or 465 + ssl.
 */

return [
    'smtp_host' => 'mail.example.com',
    'smtp_port' => 587,
    'smtp_secure' => 'tls',
    'smtp_user' => 'forms@example.com',
    'smtp_pass' => 'CHANGE_ME',

    'mail_from_email' => 'forms@example.com',
    'mail_from_name' => 'Website contact form',

    'mail_to' => 'staff@example.com',
    'mail_to_name' => 'Inbox',

    /** After classic (non-AJAX) form POST */
    'redirect_success_url' => '/contact/?sent=1',

    /** If set, POST must include cf-turnstile-response (env: TURNSTILE_SECRET) */
    'turnstile_secret' => '',

    /**
     * Optional: field names (lowercase) treated as honeypots — if any non-empty,
     * the handler returns fake success (anti-bot). Default includes company, website, url.
     */
    'honeypot_fields' => ['company', 'website', 'url', 'fax', 'phone_ext'],

    /** If visitor email is not in a field named email, set the exact field name here */
    'reply_to_field' => '',

    /** When false, forms without a detectable visitor email still send (no Reply-To) */
    'require_reply_email' => true,

    /** Used when the form does not send a subject field */
    'default_mail_subject' => 'Website form submission',

    /**
     * When false (the literal boolean, not the string 'false'), the email leaves out the visitor's
     * IP address and browser User-Agent. The submitted fields are unchanged. The IP is still used
     * for the rate limit and for Turnstile verification; this only changes what is emailed.
     * Config file only (no env var).
     */
    'include_client_details' => true,

    /**
     * Rate limits: per visitor IP (see resolve_client_ip). Site bucket defaults to this install path.
     * Optional overrides:
     *   trust_cloudflare_ip — use CF-Connecting-IP when REMOTE_ADDR is a Cloudflare edge (default true)
     *   trust_forwarded_for — trust X-Forwarded-For only if you set this true explicitly
     *   rate_limit_site_id — override the default install-path bucket for counters
     */
    // 'rate_limit_site_id' => 'example.com',
    // 'trust_forwarded_for' => false,
];
