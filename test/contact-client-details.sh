#!/usr/bin/env bash
# include_client_details: by default the email body carries the visitor's IP and User-Agent; a site that
# sets it to false gets the same fields without those two lines. The rate limit keeps working either way.
# Posts a real form to contact.php under PHP's built-in server, with a stand-in PHPMailer that writes the
# body to a file instead of sending it. CONTACT_PHP picks another copy of contact.php to run (to compare).
set -euo pipefail
cd "$(dirname "$0")/.."
contact=${CONTACT_PHP:-static-site-contact/contact.php}
tmp=$(mktemp -d)
server_pid=""
# shellcheck disable=SC2329 # called by the trap
cleanup() {
  if [ -n "$server_pid" ]; then kill "$server_pid" 2>/dev/null || true; fi
  rm -rf "$tmp"
}
trap cleanup EXIT

site="$tmp/site"
mkdir -p "$site/html/vendor" "$site/private"
cp "$contact" "$site/html/contact.php"
cat > "$site/html/vendor/autoload.php" <<'PHP'
<?php
namespace PHPMailer\PHPMailer;

class Exception extends \Exception
{
}

class PHPMailer
{
    public const CHARSET_UTF8 = 'utf-8';
    public const ENCRYPTION_SMTPS = 'ssl';
    public const ENCRYPTION_STARTTLS = 'tls';
    public $CharSet = '';
    public $Host = '';
    public $SMTPAuth = false;
    public $Username = '';
    public $Password = '';
    public $Port = 0;
    public $SMTPSecure = '';
    public $Subject = '';
    public $Body = '';
    public $ErrorInfo = '';

    public function __construct($exceptions = null)
    {
    }

    public function isSMTP(): void
    {
    }

    public function setFrom($address, $name = ''): bool
    {
        return true;
    }

    public function addAddress($address, $name = ''): bool
    {
        return true;
    }

    public function addReplyTo($address, $name = ''): bool
    {
        return true;
    }

    public function send(): bool
    {
        file_put_contents(dirname(__DIR__, 2) . '/sent-body.txt', $this->Body);

        return true;
    }
}
PHP

write_config() { # $1 = extra config line, may be empty
  cat > "$site/private/smtp.config.php" <<PHP
<?php return ['smtp_host' => 'mail.example.com', 'smtp_user' => 'f@example.com', 'smtp_pass' => 'x',
    'mail_from_email' => 'f@example.com', 'mail_to' => 'o@example.com', $1];
PHP
}

# shellcheck disable=SC2016 # PHP variables, not shell
port=$(php -r '$s = stream_socket_server("tcp://127.0.0.1:0"); echo explode(":", stream_socket_get_name($s, false))[1];')
# OPcache off: the config file is rewritten between requests and must be read fresh every time.
php -d opcache.enable=0 -S "127.0.0.1:$port" -t "$site/html" > "$tmp/server.log" 2>&1 &
server_pid=$!
for _ in $(seq 1 50); do
  if curl -s -o /dev/null "http://127.0.0.1:$port/contact.php"; then break; fi
  sleep 0.1
done
if ! kill -0 "$server_pid" 2>/dev/null; then
  echo "FAIL: the PHP test server did not start on port $port"; cat "$tmp/server.log"; exit 1
fi

ua='ClientDetailsTest/1.0'
submit() { # $1 = name of the case; saves the body as $tmp/body-$1.txt
  local out
  rm -f "$site/sent-body.txt"
  out=$(curl -sS -A "$ua" -H 'Accept: application/json' \
    --form-string 'name=Ana Test' --form-string 'email=ana@example.com' --form-string 'message=Hello there' \
    --form-string 'privacy_consent=yes' --form-string 'privacy_policy_version=2026-11' \
    "http://127.0.0.1:$port/contact.php")
  if [ "$out" != '{"ok":true,"error":""}' ] || [ ! -f "$site/sent-body.txt" ]; then
    echo "FAIL: [$1] the submission was not accepted: $out"; cat "$tmp/server.log"; exit 1
  fi
  cp "$site/sent-body.txt" "$tmp/body-$1.txt"
}
show() { echo "----- email body: $1 -----"; cat "$tmp/body-$1.txt"; echo; echo "-----"; }
fields_of() { sed -n '/^--- Fields ---$/,$p' "$tmp/body-$1.txt"; }

fails=0
with_details=$(printf '%s\n' '--- Form submission ---' 'IP: 127.0.0.1' "UA: $ua" '' '--- Fields ---' \
  'name: Ana Test' 'email: ana@example.com' 'message: Hello there' 'privacy_consent: yes' 'privacy_policy_version: 2026-11')
without_details=$(printf '%s\n' '--- Form submission ---' '--- Fields ---' \
  'name: Ana Test' 'email: ana@example.com' 'message: Hello there' 'privacy_consent: yes' 'privacy_policy_version: 2026-11')

expect_body() { # $1 = case, $2 = expected body, $3 = what is being checked
  if [ "$(cat "$tmp/body-$1.txt")" = "$2" ]; then
    echo "ok:   $3"
  else
    echo "FAIL: $3"; show "$1"; fails=$((fails + 1))
  fi
}

write_config ''
submit unset
expect_body unset "$with_details" 'key not set: the body has the IP and UA lines (unchanged default)'

write_config "'include_client_details' => true"
submit true
expect_body true "$with_details" 'include_client_details => true: the body has the IP and UA lines'

# Only the boolean false turns it off, like require_reply_email.
write_config "'include_client_details' => 'false'"
submit string
expect_body string "$with_details" "include_client_details => 'false' (a string) does not turn it off"

write_config "'include_client_details' => false"
submit false
expect_body false "$without_details" 'include_client_details => false: no IP line, no UA line, no empty spacer'
if grep -qE '127\.0\.0\.1|ClientDetailsTest' "$tmp/body-false.txt"; then
  echo "FAIL: the IP or User-Agent still appears somewhere in the body"; fails=$((fails + 1))
fi

if [ "$(fields_of unset)" = "$(fields_of false)" ]; then
  echo "ok:   the submitted fields are the same with and without the client details"
else
  echo "FAIL: the submitted fields differ between the two settings"; fails=$((fails + 1))
fi

# The per-IP rate limit does not depend on the setting: all four sends above were counted for this IP.
# shellcheck disable=SC2016 # PHP variables, not shell
rate_count() { php -r '$j = json_decode(file_get_contents($argv[1]), true); echo count($j["success"]) . "/" . count($j["attempts"]);' "$1"; }
rate_file=$(find "$site/html/.rate-limit" -name 'rl-*.json' 2>/dev/null | head -1 || true)
if [ -n "$rate_file" ] && [ "$(rate_count "$rate_file")" = 4/4 ]; then
  echo "ok:   the per-IP rate limit counted every send, including the one without client details"
else
  echo "FAIL: the per-IP rate limit did not count all four sends"; fails=$((fails + 1))
fi

show unset
show false
exit "$fails"
