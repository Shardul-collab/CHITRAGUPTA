#!/usr/bin/env bash
# =============================================================================
#  publish_prep.sh — Chitragupta GitHub publish readiness script
#  Safe · Interactive · Idempotent
# =============================================================================
set -euo pipefail

# ── Colours ──────────────────────────────────────────────────────────────────
RED='\033[0;31m'; YELLOW='\033[1;33m'; GREEN='\033[0;32m'
CYAN='\033[0;36m'; BOLD='\033[1m'; RESET='\033[0m'

ok()   { echo -e "${GREEN}  ✔  $*${RESET}"; }
warn() { echo -e "${YELLOW}  ⚠  $*${RESET}"; }
info() { echo -e "${CYAN}  ➜  $*${RESET}"; }
err()  { echo -e "${RED}  ✖  $*${RESET}"; }
ask()  { echo -e "${BOLD}${CYAN}  ?  $*${RESET}"; }

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO_ROOT"

echo ""
echo -e "${BOLD}╔══════════════════════════════════════════════════════════╗${RESET}"
echo -e "${BOLD}║          Chitragupta — GitHub Publish Prep               ║${RESET}"
echo -e "${BOLD}╚══════════════════════════════════════════════════════════╝${RESET}"
echo ""

# =============================================================================
# SECTION 1 — METADATA PROMPTING
# =============================================================================
echo -e "${BOLD}── 1/6  Repo Metadata ──────────────────────────────────────${RESET}"
echo ""

ask "GitHub username (e.g. janedoe):"
read -r GH_USER
GH_USER="${GH_USER:-your-username}"

ask "Repository name (e.g. chitragupta):"
read -r GH_REPO
GH_REPO="${GH_REPO:-chitragupta}"

ask "One-line description for GitHub (leave blank to skip):"
read -r GH_DESC
GH_DESC="${GH_DESC:-Voice-driven structured logging into Notion}"

echo ""
ok "Metadata captured: ${GH_USER}/${GH_REPO}"

# =============================================================================
# SECTION 2 — REQUIRED FILE VALIDATION
# =============================================================================
echo ""
echo -e "${BOLD}── 2/6  Validating Required Files ──────────────────────────${RESET}"
echo ""

MISSING=0

check_file() {
  local f="$1"
  if [[ -f "$f" ]]; then
    ok "$f found"
  else
    err "$f is MISSING"
    MISSING=1
  fi
}

check_file "README.md"
check_file "requirements.txt"

if [[ -f "main.py" ]] || [[ -f "api_server.py" ]]; then
  ok "Entry point found (main.py / api_server.py)"
else
  err "Neither main.py nor api_server.py exists — no entry point!"
  MISSING=1
fi

if [[ $MISSING -ne 0 ]]; then
  warn "One or more required files are missing. Continue anyway? [y/N]"
  read -r _ans
  [[ "${_ans,,}" == "y" ]] || { err "Aborting."; exit 1; }
fi

# =============================================================================
# SECTION 3 — .gitignore
# =============================================================================
echo ""
echo -e "${BOLD}── 3/6  .gitignore ─────────────────────────────────────────${RESET}"
echo ""

GITIGNORE_PATH=".gitignore"
GITIGNORE_MARKER="# chitragupta-managed"

if [[ -f "$GITIGNORE_PATH" ]] && grep -qF "$GITIGNORE_MARKER" "$GITIGNORE_PATH"; then
  ok ".gitignore already up-to-date (idempotent — skipping)"
else
  if [[ -f "$GITIGNORE_PATH" ]]; then
    info "Appending Chitragupta block to existing .gitignore"
    echo "" >> "$GITIGNORE_PATH"
  else
    info "Creating .gitignore"
  fi

  cat >> "$GITIGNORE_PATH" <<'GITIGNORE'
# chitragupta-managed
# === Python ===
__pycache__/
*.py[cod]
*$py.class
*.so
.Python
build/
dist/
*.egg-info/
.eggs/
*.egg
pip-wheel-metadata/
.pytest_cache/
.mypy_cache/
.dmypy.json
dmypy.json
.ruff_cache/
htmlcov/
.coverage
.coverage.*
coverage.xml
*.cover

# === Virtual environments ===
.venv/
venv/
env/
ENV/

# === Environment & secrets ===
.env
.env.*
!.env.example

# === Logs ===
logs/
*.log

# === Local data state (runtime-generated) ===
data/session_memory.json
data/write_journal.json

# === OS ===
.DS_Store
Thumbs.db
desktop.ini

# === IDE ===
.idea/
.vscode/
*.swp
*.swo

# === Misc ===
chitragupta_context.txt
GITIGNORE

  ok ".gitignore written"
fi

# =============================================================================
# SECTION 4 — .env.example
# =============================================================================
echo ""
echo -e "${BOLD}── 4/6  .env.example ───────────────────────────────────────${RESET}"
echo ""

ENV_EXAMPLE=".env.example"

if [[ -f "$ENV_EXAMPLE" ]]; then
  ok ".env.example already exists — skipping"
else
  warn ".env.example not found. Create it now? [Y/n]"
  read -r _ans
  if [[ "${_ans,,}" != "n" ]]; then
    cat > "$ENV_EXAMPLE" <<'ENVEXAMPLE'
# ──────────────────────────────────────────────────
#  Chitragupta — environment variable template
#  Copy to .env and fill in your values.
#  NEVER commit .env to version control.
# ──────────────────────────────────────────────────

# ── Notion (required) ──────────────────────────────
NOTION_TOKEN=secret_...          # Your Notion integration token
NOTION_PAGE_ID=                  # Parent page ID (optional — can type at runtime)

# ── API server ─────────────────────────────────────
API_KEY=your-secret-key          # Leave empty to disable auth in dev
CORS_ORIGINS=*                   # Comma-separated origins, or * for all

# ── Voice ──────────────────────────────────────────
WHISPER_MODEL=base               # tiny | base | small | medium | large

# ── Scheduler ──────────────────────────────────────
SCHEDULE_TIME=09:00              # HH:MM — daily prompt time

# ── Logging ────────────────────────────────────────
LOG_LEVEL=INFO                   # DEBUG | INFO | WARNING | ERROR

# ── Server ─────────────────────────────────────────
PORT=8000
ENVEXAMPLE
    ok ".env.example created"
  else
    warn "Skipped .env.example — remember to add it before publishing"
  fi
fi

# Sanity check: warn if .env itself is not gitignored
if [[ -f ".env" ]] && ! grep -qE '^\.env$' .gitignore 2>/dev/null; then
  warn ".env exists but does not appear in .gitignore — DOUBLE-CHECK before pushing!"
fi

# =============================================================================
# SECTION 5 — LICENSE
# =============================================================================
echo ""
echo -e "${BOLD}── 5/6  LICENSE ────────────────────────────────────────────${RESET}"
echo ""

if [[ -f "LICENSE" ]]; then
  ok "LICENSE already exists — skipping"
else
  warn "No LICENSE file found."
  ask "Choose a license:  [1] MIT (default)  [2] Apache 2.0  [3] Skip"
  read -r _lic_choice
  _lic_choice="${_lic_choice:-1}"

  YEAR="$(date +%Y)"
  ask "Author/organisation name for the license:"
  read -r LIC_AUTHOR
  LIC_AUTHOR="${LIC_AUTHOR:-$(git config user.name 2>/dev/null || echo 'The Author')}"

  case "$_lic_choice" in
    1|"")
      cat > LICENSE <<MITLICENSE
MIT License

Copyright (c) ${YEAR} ${LIC_AUTHOR}

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
MITLICENSE
      ok "MIT LICENSE created"
      ;;
    2)
      cat > LICENSE <<APACHELICENSE
                                 Apache License
                           Version 2.0, January 2004
                        http://www.apache.org/licenses/

Copyright ${YEAR} ${LIC_AUTHOR}

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

    http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
APACHELICENSE
      ok "Apache 2.0 LICENSE created"
      ;;
    3)
      warn "Skipped LICENSE — remember to add one before publishing"
      ;;
    *)
      warn "Invalid choice — skipping LICENSE"
      ;;
  esac
fi

# =============================================================================
# SECTION 6 — CLEANUP
# =============================================================================
echo ""
echo -e "${BOLD}── 6/6  Cleanup ────────────────────────────────────────────${RESET}"
echo ""

# ── __pycache__ dirs ──────────────────────────────────────────────────────────
PYCACHE_DIRS=$(find . -type d -name "__pycache__" -not -path "./.git/*" 2>/dev/null | wc -l | tr -d ' ')
if [[ "$PYCACHE_DIRS" -gt 0 ]]; then
  info "Found ${PYCACHE_DIRS} __pycache__/ director(ies). Remove them? [Y/n]"
  read -r _ans
  if [[ "${_ans,,}" != "n" ]]; then
    find . -type d -name "__pycache__" -not -path "./.git/*" -exec rm -rf {} + 2>/dev/null || true
    ok "__pycache__/ directories removed"
  else
    warn "Skipped __pycache__/ removal"
  fi
else
  ok "No __pycache__/ directories found"
fi

# ── .pyc files ────────────────────────────────────────────────────────────────
PYC_FILES=$(find . -name "*.pyc" -not -path "./.git/*" 2>/dev/null | wc -l | tr -d ' ')
if [[ "$PYC_FILES" -gt 0 ]]; then
  info "Found ${PYC_FILES} .pyc file(s). Remove them? [Y/n]"
  read -r _ans
  if [[ "${_ans,,}" != "n" ]]; then
    find . -name "*.pyc" -not -path "./.git/*" -delete 2>/dev/null || true
    ok ".pyc files removed"
  else
    warn "Skipped .pyc removal"
  fi
else
  ok "No .pyc files found"
fi

# ── logs/ directory ───────────────────────────────────────────────────────────
if [[ -d "logs" ]] && [[ -n "$(ls -A logs 2>/dev/null)" ]]; then
  info "logs/ directory contains files. Clear log contents? [y/N]"
  read -r _ans
  if [[ "${_ans,,}" == "y" ]]; then
    find logs/ -type f -delete 2>/dev/null || true
    ok "logs/ cleared"
  else
    warn "Skipped logs/ cleanup — ensure logs/ is in .gitignore"
  fi
else
  ok "logs/ is empty or absent"
fi

# ── runtime data/ state files ─────────────────────────────────────────────────
for _statefile in "data/session_memory.json" "data/write_journal.json"; do
  if [[ -f "$_statefile" ]]; then
    info "$_statefile is a runtime state file. Remove before commit? [Y/n]"
    read -r _ans
    if [[ "${_ans,,}" != "n" ]]; then
      rm "$_statefile"
      ok "$_statefile removed"
    else
      warn "Keeping $_statefile — make sure it's gitignored"
    fi
  fi
done

# ── system test / ad-hoc scripts ─────────────────────────────────────────────
SYSTESTS=$(find . -maxdepth 1 -name "system_test_*.py" 2>/dev/null | sort)
if [[ -n "$SYSTESTS" ]]; then
  warn "Ad-hoc test scripts found (not in a tests/ package):"
  echo "$SYSTESTS" | sed 's/^/       /'
  ask "Move them to a tests/ directory? [Y/n]"
  read -r _ans
  if [[ "${_ans,,}" != "n" ]]; then
    mkdir -p tests
    # Create an __init__.py so pytest picks them up
    touch tests/__init__.py
    for _f in $SYSTESTS; do
      mv "$_f" "tests/$(basename "$_f")"
      ok "Moved $( basename "$_f") → tests/"
    done
  else
    warn "Left system_test_*.py in root — consider moving them later"
  fi
fi

# ── context dump file ─────────────────────────────────────────────────────────
if [[ -f "chitragupta_context.txt" ]]; then
  info "chitragupta_context.txt is a local dev artefact. Remove it? [Y/n]"
  read -r _ans
  if [[ "${_ans,,}" != "n" ]]; then
    rm "chitragupta_context.txt"
    ok "chitragupta_context.txt removed"
  else
    warn "Keeping chitragupta_context.txt — add it to .gitignore if needed"
  fi
fi

# =============================================================================
# README clone URL patch
# =============================================================================
echo ""
info "Patching README.md clone URL placeholder → ${GH_USER}/${GH_REPO} …"
if grep -q "your-username/chitragupta" README.md 2>/dev/null; then
  # Use a temp file to stay safe and idempotent
  sed "s|your-username/chitragupta|${GH_USER}/${GH_REPO}|g" README.md > README.md.tmp && mv README.md.tmp README.md
  ok "README.md clone URL updated"
else
  ok "README.md clone URL already looks correct (or placeholder absent)"
fi

# =============================================================================
# GIT SETUP
# =============================================================================
echo ""
echo -e "${BOLD}── Git Initialisation ──────────────────────────────────────${RESET}"
echo ""

if [[ -d ".git" ]]; then
  ok "Git repo already initialised"
else
  git init -b main
  ok "git init complete (branch: main)"
fi

# Ensure git user is set (needed for commit)
GIT_USER="$(git config user.name 2>/dev/null || true)"
GIT_EMAIL="$(git config user.email 2>/dev/null || true)"

if [[ -z "$GIT_USER" ]]; then
  ask "git user.name not set. Enter your name:"
  read -r _gname
  git config user.name "$_gname"
fi
if [[ -z "$GIT_EMAIL" ]]; then
  ask "git user.email not set. Enter your email:"
  read -r _gemail
  git config user.email "$_gemail"
fi

# Stage everything
git add -A

# Check if there is anything to commit
if git diff --cached --quiet 2>/dev/null; then
  ok "Nothing new to commit (working tree already clean)"
else
  ask "Ready to create initial commit. Message [Initial commit]:"
  read -r _cmsg
  _cmsg="${_cmsg:-Initial commit}"
  git commit -m "$_cmsg"
  ok "Commit created: \"$_cmsg\""
fi

# =============================================================================
# FINAL CHECKLIST SUMMARY
# =============================================================================
echo ""
echo -e "${BOLD}╔══════════════════════════════════════════════════════════╗${RESET}"
echo -e "${BOLD}║               Publish Readiness Summary                  ║${RESET}"
echo -e "${BOLD}╚══════════════════════════════════════════════════════════╝${RESET}"
echo ""

_check() {
  local label="$1"; local path="$2"
  if [[ -e "$path" ]]; then
    ok "$label"
  else
    warn "$label  ← MISSING"
  fi
}

_check "README.md"          "README.md"
_check "requirements.txt"   "requirements.txt"
_check "main.py"            "main.py"
_check "api_server.py"      "api_server.py"
_check ".gitignore"         ".gitignore"
_check ".env.example"       ".env.example"
_check "LICENSE"            "LICENSE"

echo ""

# =============================================================================
# NEXT-STEP COMMANDS
# =============================================================================
echo -e "${BOLD}── Next: push to GitHub ────────────────────────────────────${RESET}"
echo ""
echo -e "  ${CYAN}# 1. Create the repo on GitHub (CLI — requires gh auth login)${RESET}"
echo -e "  ${BOLD}gh repo create ${GH_USER}/${GH_REPO} --public --description \"${GH_DESC}\" --source=. --remote=origin --push${RESET}"
echo ""
echo -e "  ${CYAN}# — OR — create it manually at https://github.com/new, then:${RESET}"
echo ""
echo -e "  ${CYAN}# 2. Add remote${RESET}"
echo -e "  ${BOLD}git remote add origin https://github.com/${GH_USER}/${GH_REPO}.git${RESET}"
echo ""
echo -e "  ${CYAN}# 3. Push${RESET}"
echo -e "  ${BOLD}git push -u origin main${RESET}"
echo ""
echo -e "  ${CYAN}# 4. Verify Swagger UI (once deployed / running locally)${RESET}"
echo -e "  ${BOLD}open http://localhost:8000/docs${RESET}"
echo ""
echo -e "${GREEN}${BOLD}  All done. Chitragupta is ready to ship. 🚀${RESET}"
echo ""
