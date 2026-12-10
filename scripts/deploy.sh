#!/usr/bin/env bash
# Deploy the static export (out/) to Libyan Spider cPanel over SSH.
#
#   bash scripts/deploy.sh          # build + DRY RUN: shows what would change, changes nothing
#   bash scripts/deploy.sh --go     # build + upload for real
#
# Needs the "bctei" host in ~/.ssh/config (see README → "Deploy over SSH").
# Override with: DEPLOY_HOST=other-alias DEPLOY_PATH=public_html bash scripts/deploy.sh
#
# The server has no rsync, so this uses tar over SSH:
#   1. stream out/ into ~/.deploy-staging on the server (public_html untouched)
#   2. compare staging with public_html and print the plan
#   3. --go only: copy staging over public_html, then delete stale files
# Staging first means a dropped connection never leaves a half-deployed site.
set -euo pipefail

HOST="${DEPLOY_HOST:-bctei}"
REMOTE_PATH="${DEPLOY_PATH:-public_html}"
REMOTE_PATH="${REMOTE_PATH%/}"

cd "$(dirname "$0")/.."

if [[ "${1:-}" == "--go" ]]; then
  MODE=go; echo "==> REAL deploy to ${HOST}:${REMOTE_PATH}"
else
  MODE=dry; echo "==> DRY RUN (nothing on the live site is changed). Re-run with --go to deploy."
fi

echo "==> Checking SSH connection to ${HOST}"
ssh -o BatchMode=yes -o ConnectTimeout=10 "$HOST" true

echo "==> Building static export"
if command -v pnpm >/dev/null; then pnpm build; else npx -y pnpm@9 build; fi
[[ -f out/index.html ]] || { echo "out/index.html missing — build failed?" >&2; exit 1; }

echo "==> Uploading build to ${HOST}:~/.deploy-staging"
tar -C out -czf - . | ssh -o BatchMode=yes "$HOST" \
  'rm -rf ~/.deploy-staging && mkdir ~/.deploy-staging && tar -xzf - -C ~/.deploy-staging'

# Runs on the server. Protected paths live only on the server and are never
# compared, overwritten or deleted: Apache rules, SSL validation, cgi-bin,
# PHP settings, logs.
ssh -o BatchMode=yes "$HOST" bash -s -- "$MODE" "$REMOTE_PATH" <<'REMOTE'
set -euo pipefail
mode="$1"; live="$HOME/$2"; stage="$HOME/.deploy-staging"
[[ -d "$live" ]] || { echo "Remote folder $live not found" >&2; exit 1; }

list_live() {
  cd "$live" && find . -mindepth 1 \( -path ./.htaccess -o -path ./.well-known \
    -o -path ./cgi-bin -o -path ./.user.ini -o -path ./error_log \) -prune -o -print | sort
}
list_stage() { cd "$stage" && find . -mindepth 1 | sort; }

# cPanel's jailshell has no /dev/fd, so no <(...) process substitution: use files.
list_live  > "$stage.live.lst"
list_stage > "$stage.stage.lst"
stale=$(comm -23 "$stage.live.lst" "$stage.stage.lst")
new=$(comm -13 "$stage.live.lst" "$stage.stage.lst")
rm -f "$stage.live.lst" "$stage.stage.lst"
changed=$(cd "$stage" && find . -type f | sort | while read -r f; do
  if [[ -f "$live/$f" ]] && ! cmp -s "$f" "$live/$f"; then echo "$f"; fi; done)

count() { if [[ -z "$1" ]]; then echo 0; else wc -l <<<"$1"; fi; }
echo "==> Plan: $(count "$new") new, $(count "$changed") changed, $(count "$stale") to delete"
if [[ -n "$new" ]];     then sed 's/^/  + /' <<<"$new"; fi
if [[ -n "$changed" ]]; then sed 's/^/  ~ /' <<<"$changed"; fi
if [[ -n "$stale" ]];   then sed 's/^/  - /' <<<"$stale"; fi

if [[ "$mode" == go ]]; then
  cp -a "$stage/." "$live/"
  if [[ -n "$stale" ]]; then (cd "$live" && xargs -d '\n' rm -rf -- <<<"$stale"); fi
  rm -rf "$stage"
  echo "==> Deployed. Check https://bctei.ly/"
else
  rm -rf "$stage"
  echo "==> Dry run finished. Re-run with --go to apply."
fi
REMOTE
