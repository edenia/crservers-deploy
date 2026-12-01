#!/usr/bin/env bash
# Rate-limit cleanup: contact.php deletes .rate-limit/rl-*.json files that nobody has written to for an
# hour (every time in them has expired), when a submission arrives, at most once every 10 minutes.
# It must leave fresh counter files, the .htaccess deny rule and unrelated files alone.
# Posts a real form to contact.php under PHP's built-in server with a stand-in PHPMailer.
# CONTACT_PHP picks another copy of contact.php to run (to compare).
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
rl="$site/html/.rate-limit"
mkdir -p "$site/html/vendor" "$site/private" "$rl"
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
        return true;
    }
}
PHP
cat > "$site/private/smtp.config.php" <<'PHP'
<?php return ['smtp_host' => 'mail.example.com', 'smtp_user' => 'f@example.com', 'smtp_pass' => 'x',
    'mail_from_email' => 'f@example.com', 'mail_to' => 'o@example.com'];
PHP

# shellcheck disable=SC2016 # PHP variables, not shell
age() { php -r 'touch($argv[1], time() - (int) $argv[2]);' "$1" "$2"; } # $1 = file, $2 = seconds old
stale_file() { # $1 = name; a counter file last written $2 seconds ago
  echo '{"attempts":[1],"success":[1]}' > "$rl/$1"
  age "$rl/$1" "$2"
}

# shellcheck disable=SC2016 # PHP variables, not shell
port=$(php -r '$s = stream_socket_server("tcp://127.0.0.1:0"); echo explode(":", stream_socket_get_name($s, false))[1];')
php -d opcache.enable=0 -S "127.0.0.1:$port" -t "$site/html" > "$tmp/server.log" 2>&1 &
server_pid=$!
for _ in $(seq 1 50); do
  if curl -s -o /dev/null "http://127.0.0.1:$port/contact.php"; then break; fi
  sleep 0.1
done
if ! kill -0 "$server_pid" 2>/dev/null; then
  echo "FAIL: the PHP test server did not start on port $port"; cat "$tmp/server.log"; exit 1
fi

# shellcheck disable=SC2016 # PHP variables, not shell
rate_count() { php -r '$j = json_decode(file_get_contents($argv[1]), true); echo count($j["success"]) . "/" . count($j["attempts"]);' "$1"; }
submit() { # $1 = name of the case
  local out
  out=$(curl -sS -H 'Accept: application/json' \
    --form-string 'name=Ana Test' --form-string 'email=ana@example.com' --form-string 'message=Hello there' \
    "http://127.0.0.1:$port/contact.php")
  if [ "$out" != '{"ok":true,"error":""}' ]; then
    echo "FAIL: [$1] the submission was not accepted: $out"; cat "$tmp/server.log"; exit 1
  fi
}

fails=0
expect_gone() { # $1 = file name, $2 = what is being checked
  if [ ! -e "$rl/$1" ]; then echo "ok:   $2"; else echo "FAIL: $2"; fails=$((fails + 1)); fi
}
expect_kept() {
  if [ -e "$rl/$1" ]; then echo "ok:   $2"; else echo "FAIL: $2"; fails=$((fails + 1)); fi
}

# What an install that predates the cleanup looks like: old counter files, the deny rule, something unrelated.
echo 'Require all denied' > "$rl/.htaccess"
age "$rl/.htaccess" 90000
stale_file rl-site-aaaa.json 90000   # a day old
stale_file rl-site-bbbb.json 3700    # just over the hour
stale_file rl-site-cccc.json 1800    # half an hour: still inside the window
echo 'not a counter' > "$rl/notes.txt"
age "$rl/notes.txt" 90000
echo '{}' > "$rl/other.json"
age "$rl/other.json" 90000

submit first
expect_gone rl-site-aaaa.json 'a counter file a day old is deleted'
expect_gone rl-site-bbbb.json 'a counter file just over an hour old is deleted'
expect_kept rl-site-cccc.json 'a counter file written within the hour is kept'
expect_kept .htaccess 'the .htaccess deny rule is kept'
expect_kept notes.txt 'a file that is not a counter is kept'
expect_kept other.json 'a .json file without the rl- prefix is kept'
expect_kept .last-cleanup 'the cleanup marker was written'
if [ ! -s "$rl/.last-cleanup" ]; then
  echo "ok:   the cleanup marker is empty (no visitor data in it)"
else
  echo "FAIL: the cleanup marker has content"; fails=$((fails + 1))
fi

# The sender's own counter still works after a cleanup pass.
own=$(find "$rl" -name 'rl-*.json' ! -name 'rl-site-*' | head -1 || true)
if [ -n "$own" ] && [ "$(rate_count "$own")" = 1/1 ]; then
  echo "ok:   the sender's own counter file recorded the send"
else
  echo "FAIL: the sender's own counter file is missing or wrong"; fails=$((fails + 1))
fi

# Throttle: a second submission right away does not scan the folder again.
stale_file rl-site-dddd.json 90000
submit throttled
expect_kept rl-site-dddd.json 'no second cleanup within 10 minutes of the last one'

# Once the marker is older than 10 minutes, the next submission cleans again.
age "$rl/.last-cleanup" 700
submit after-interval
expect_gone rl-site-dddd.json 'the next cleanup runs once the marker is older than 10 minutes'

# The sender's own stale file is replaced, not kept: its old times are gone and the new send is counted.
age "$own" 4000
age "$rl/.last-cleanup" 700
submit own-stale
if [ -e "$own" ] && [ "$(rate_count "$own")" = 1/1 ]; then
  echo "ok:   the sender's own stale file was deleted and started again"
else
  echo "FAIL: the sender's own stale file was not reset"; fails=$((fails + 1))
fi

# A large backlog is cleared 2000 files per pass, and a pass that stopped early does not wait 10 minutes.
# shellcheck disable=SC2016 # PHP variables, not shell
php -r 'for ($i = 0; $i < 2100; $i++) { $f = $argv[1] . "/rl-bulk-" . $i . ".json"; file_put_contents($f, "{}"); touch($f, time() - 90000); }' "$rl"
count_bulk() { find "$rl" -name 'rl-bulk-*.json' | wc -l | tr -d ' '; }
age "$rl/.last-cleanup" 700
submit backlog-1
if [ "$(count_bulk)" = 100 ]; then
  echo "ok:   one pass deletes at most 2000 files"
else
  echo "FAIL: after one pass $(count_bulk) of 2100 backlog files are left (expected 100)"; fails=$((fails + 1))
fi
submit backlog-2
if [ "$(count_bulk)" = 0 ]; then
  echo "ok:   the next submission finishes the backlog without waiting 10 minutes"
else
  echo "FAIL: $(count_bulk) backlog files are left after the second pass"; fails=$((fails + 1))
fi

# Exactly at the cap with only a fresh file left: the pass is complete, so the next one waits 10 minutes.
# shellcheck disable=SC2016 # PHP variables, not shell
php -r 'for ($i = 0; $i < 2000; $i++) { $f = $argv[1] . "/rl-bulk-" . $i . ".json"; file_put_contents($f, "{}"); touch($f, time() - 90000); }' "$rl"
age "$rl/.last-cleanup" 700
submit cap-exact
stale_file rl-site-ffff.json 90000
submit cap-exact-next
if [ "$(count_bulk)" = 0 ] && [ -e "$rl/rl-site-ffff.json" ]; then
  echo "ok:   a pass that deleted everything stale does not re-arm itself"
else
  echo "FAIL: after a complete pass at the cap, the next submission cleaned again"; fails=$((fails + 1))
fi
rm -f "$rl/rl-site-ffff.json"

# A folder the cleanup cannot write to never blocks a submission (skipped when running as root).
if [ "$(id -u)" != 0 ]; then
  stale_file rl-site-eeee.json 90000
  rm -f "$rl/.last-cleanup"
  chmod 555 "$rl"
  submit read-only
  chmod 755 "$rl"
  expect_kept rl-site-eeee.json 'a read-only folder: the submission is accepted and nothing is deleted'
fi

exit "$fails"
