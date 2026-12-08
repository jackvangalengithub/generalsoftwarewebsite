#!/usr/bin/env bash
# Deploy the static site in ./site to TransIP web hosting via rsync over SSH.
#
# Usage:
#   ./deploy.sh            # deploy
#   ./deploy.sh --dry-run  # show what would change, upload nothing
#
# Config is read from .env.deploy (see .env.deploy.example).
set -euo pipefail

cd "$(dirname "$0")"

DRY_RUN=""
for arg in "$@"; do
  case "$arg" in
    -n|--dry-run) DRY_RUN="--dry-run" ;;
    -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 1 ;;
  esac
done

ENV_FILE=".env.deploy"
if [[ ! -f "$ENV_FILE" ]]; then
  echo "Error: $ENV_FILE not found. Copy .env.deploy.example to $ENV_FILE and fill it in." >&2
  exit 1
fi
# shellcheck disable=SC1090
source "$ENV_FILE"

: "${TRANSIP_USER:?TRANSIP_USER is not set in $ENV_FILE}"
: "${TRANSIP_HOST:?TRANSIP_HOST is not set in $ENV_FILE}"
: "${TRANSIP_PATH:?TRANSIP_PATH is not set in $ENV_FILE}"
TRANSIP_PORT="${TRANSIP_PORT:-22}"
SSH_KEY="${SSH_KEY:-}"
SITE_URL="${SITE_URL:-http://generalsoftware.nl/}"

if [[ ! -f site/index.html ]]; then
  echo "Error: site/index.html not found." >&2
  exit 1
fi

SSH_OPTS=(-p "$TRANSIP_PORT" -o BatchMode=yes -o StrictHostKeyChecking=accept-new)
if [[ -n "$SSH_KEY" ]]; then
  SSH_KEY="${SSH_KEY/#\~/$HOME}"
  if [[ ! -f "$SSH_KEY" ]]; then
    echo "Error: SSH key $SSH_KEY not found." >&2
    exit 1
  fi
  SSH_OPTS+=(-i "$SSH_KEY" -o IdentitiesOnly=yes)
fi

REMOTE="${TRANSIP_USER}@${TRANSIP_HOST}"
REMOTE_PATH="${TRANSIP_PATH%/}"

# Check SSH access and that the web root exists before touching anything.
echo "Checking SSH access to $REMOTE ..."
if ! ssh "${SSH_OPTS[@]}" "$REMOTE" "test -d '$REMOTE_PATH'"; then
  echo "Error: could not log in, or $REMOTE_PATH does not exist on the server." >&2
  echo "  - Is SSH enabled for this hosting package and is your public key added in TransIP?" >&2
  echo "  - Is TRANSIP_PATH right? Log in with: ssh ${SSH_OPTS[*]} $REMOTE  and run: ls" >&2
  exit 1
fi

echo "Deploying site/ -> $REMOTE:$REMOTE_PATH/ ${DRY_RUN:+(dry run)}"
rsync -avz --delete --human-readable \
  --exclude='.DS_Store' \
  --chmod=D755,F644 \
  ${DRY_RUN} \
  -e "ssh ${SSH_OPTS[*]}" \
  site/ "$REMOTE:$REMOTE_PATH/"

if [[ -n "$DRY_RUN" ]]; then
  echo "Dry run complete. Nothing was uploaded."
  exit 0
fi

# Verify the live site serves our page (not the TransIP placeholder).
echo "Checking $SITE_URL ..."
if curl -fsSL --max-time 15 "$SITE_URL" | grep -q "General Software"; then
  echo "Done. $SITE_URL is live."
else
  echo "Uploaded, but $SITE_URL does not show the new page yet." >&2
  echo "Check that the domain is linked to this hosting package and that TRANSIP_PATH is its web root." >&2
  exit 1
fi
