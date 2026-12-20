#!/usr/bin/env bash
# Publish this project to GitHub (private by default).
#   ./scripts/publish-github.sh [repo-name] [--public]
set -euo pipefail
cd "$(dirname "$0")/.."

REPO="${1:-${GITHUB_REPO:-fmcg-distribution-dms}}"
VISIBILITY="--private"; [[ "${2:-}" == "--public" || "${1:-}" == "--public" ]] && VISIBILITY="--public"
[[ "$REPO" == "--public" ]] && REPO="fmcg-distribution-dms"

command -v git >/dev/null || { echo "git is required."; exit 1; }
command -v gh  >/dev/null || { echo "GitHub CLI required: https://cli.github.com/"; exit 1; }
gh auth status >/dev/null 2>&1 || gh auth login

OWNER="${GITHUB_OWNER:-$(gh api user -q .login)}"
FULL="$OWNER/$REPO"

[ -d .git ] || git init -b main
git add -A
git diff --cached --quiet || git commit -m "Initial commit: FMCG Distribution Management System"
git branch -M main

if gh repo view "$FULL" >/dev/null 2>&1; then
  git remote get-url origin >/dev/null 2>&1 || git remote add origin "https://github.com/$FULL.git"
  git push -u origin main
else
  gh repo create "$FULL" $VISIBILITY --source=. --remote=origin --push
fi
echo "Repository: https://github.com/$FULL"
echo "Next: Render -> New -> Blueprint -> select $FULL"
