#!/usr/bin/env bash
# One-click installer for FMCG DMS.
#   ./install.sh            full guided setup (local deps + Supabase + secrets)
#   ./install.sh --local    only install deps, write .env.local, build
#   ./install.sh --help
set -euo pipefail
cd "$(dirname "$0")"

LOCAL_ONLY=0
case "${1:-}" in
  --local) LOCAL_ONLY=1 ;;
  --help|-h) sed -n '2,6p' "$0"; exit 0 ;;
esac

c() { printf '\033[1;36m%s\033[0m\n' "$*"; }
ok() { printf '\033[1;32m✔ %s\033[0m\n' "$*"; }
die() { printf '\033[1;31m✘ %s\033[0m\n' "$*" >&2; exit 1; }
ask() { local v; read -rp "$1" v; echo "${v:-${2:-}}"; }

# ---- 1. prerequisites -------------------------------------------------------
c "1/6 Checking prerequisites"
command -v node >/dev/null || die "Node.js 20+ is required (https://nodejs.org)."
NODE_MAJOR=$(node -p 'process.versions.node.split(".")[0]')
[ "$NODE_MAJOR" -ge 20 ] || die "Node 20+ required (found $(node -v))."
command -v npm >/dev/null || die "npm is required."
ok "Node $(node -v)"

# ---- 2. dependencies --------------------------------------------------------
c "2/6 Installing dependencies"
npm install --no-audit --no-fund
ok "Dependencies installed"

# ---- 3. env -----------------------------------------------------------------
c "3/6 Configuring environment"
if [ -f .env.local ] && grep -q '^VITE_SUPABASE_URL=https://' .env.local; then
  ok ".env.local already configured (kept)"
else
  echo "Leave blank to run in local demo mode (no database)."
  SB_URL=$(ask "Supabase project URL (https://xxxx.supabase.co): ")
  SB_KEY=""
  [ -n "$SB_URL" ] && SB_KEY=$(ask "Supabase anon/publishable key: ")
  GW_URL=$(ask "Database gateway URL (optional, Enter to skip): ")
  {
    echo "VITE_SUPABASE_URL=${SB_URL:-https://YOUR_PROJECT_REF.supabase.co}"
    echo "VITE_SUPABASE_ANON_KEY=${SB_KEY:-YOUR_SUPABASE_PUBLISHABLE_OR_ANON_KEY}"
    echo "VITE_DATABASE_GATEWAY_URL=${GW_URL:-}"
  } > .env.local
  ok "Wrote .env.local"
fi

# ---- 4. build check ---------------------------------------------------------
c "4/6 Type-check & build"
npm run build >/dev/null
ok "Build succeeded (dist/)"

if [ "$LOCAL_ONLY" = 1 ]; then
  echo; ok "Done. Run: npm run dev   → http://localhost:5173"; exit 0
fi

# ---- 5. Supabase ------------------------------------------------------------
c "5/6 Supabase (migrations + Edge Functions)"
DO_SB=$(ask "Deploy database & functions to Supabase now? [y/N] " n)
if [[ "$DO_SB" =~ ^[Yy] ]]; then
  REF=$(ask "Supabase project ref: ")
  ORIGIN=$(ask "Exact deployed app origin (e.g. https://fmcg-dms-web.onrender.com): ")
  [ -n "$REF" ] && [ -n "$ORIGIN" ] || die "Project ref and app origin are required."
  BOOT=$(openssl rand -hex 24 2>/dev/null || head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n')
  npx --yes supabase login
  npx supabase link --project-ref "$REF"
  npx supabase db push --remote
  npx supabase functions deploy bootstrap-global-admin
  npx supabase functions deploy invite-user
  npx supabase secrets set APP_ORIGIN="$ORIGIN" BOOTSTRAP_ADMIN_SECRET="$BOOT"
  ok "Supabase deployed"
  echo
  echo "  One-time bootstrap secret (enter it when creating the FIRST admin account):"
  echo "      $BOOT"
  echo "  Afterwards run:  npx supabase secrets unset BOOTSTRAP_ADMIN_SECRET"
fi

# ---- 6. gateway secrets -----------------------------------------------------
c "6/6 Database gateway secrets (for Render)"
VAULT=$(openssl rand -hex 32 2>/dev/null || head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n')
echo "  DB_VAULT_KEY=$VAULT"
echo "  ⚠ Save this in a password manager. Losing it makes saved DB passwords and backups unrecoverable."
echo "  Also set on Render: SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY (server-side only), CORS_ORIGIN."
echo
ok "All done. Next: ./scripts/publish-github.sh  then deploy via Render Blueprint (render.yaml)."
