#!/usr/bin/env bash
# safe-clone scanner
# -----------------------------------------------------------------------------
# Quarantine-clone a repository and STATICALLY scan it for malicious code,
# supply-chain lifecycle scripts, secret/credential exfiltration, and
# prompt-injection content BEFORE anything is copied into the workspace.
#
# Safety properties:
#   * Clone runs with git hooks disabled (core.hooksPath=/dev/null), submodules
#     off, LFS smudge off, and no interactive prompts. NO repo code is executed.
#   * Everything lands in a quarantine dir, never the workspace.
#   * This script only READS and pattern-matches. It never runs repo code.
#
# Usage:   scan.sh <git-url-or-local-path> [friendly-name]
# Emits:   a human report (markdown) + a machine list of files that need a
#          deep prompt-injection read by the isolated auditor subagent.
#          Final stdout block (KEY=VALUE) is what the calling skill parses.
# -----------------------------------------------------------------------------
set -uo pipefail

SRC="${1:-}"
NAME="${2:-}"
if [[ -z "$SRC" ]]; then
  echo "usage: scan.sh <git-url-or-local-path> [friendly-name]" >&2
  exit 2
fi

QROOT="${SAFE_CLONE_QUARANTINE:-$HOME/.claude/quarantine}"
mkdir -p "$QROOT"
TS="$(date +%Y%m%d-%H%M%S)"
[[ -z "$NAME" ]] && NAME="$(basename "${SRC%.git}")"
SLUG="$(printf '%s' "$NAME" | tr -cs 'A-Za-z0-9_.-' '-' | sed 's/^-*//;s/-*$//')"
[[ -z "$SLUG" ]] && SLUG="repo"
CLONE_DIR="$QROOT/${SLUG}-${TS}"
REPORT="$QROOT/${SLUG}-${TS}.report.md"
FLAGGED="$QROOT/${SLUG}-${TS}.flagged.txt"
: > "$FLAGGED"

HIGH=0; MED=0; LOW=0

# helper: append a finding section and bump the severity counter
finding() { # $1=SEV(HIGH|MED|LOW)  $2=title  (body on stdin)
  local sev="$1" title="$2" body; body="$(cat)"
  case "$sev" in
    HIGH) HIGH=$((HIGH+1)); local mark="🔴 HIGH" ;;
    MED)  MED=$((MED+1));   local mark="🟠 MED " ;;
    *)    LOW=$((LOW+1));   local mark="🟡 LOW " ;;
  esac
  {
    printf '\n### [%s] %s\n\n' "$mark" "$title"
    printf '%s\n' "$body"
  } >> "$REPORT"
}

# helper: ripgrep-ish search over the tree, excluding .git, capped output.
# returns matches as path:line:text ; empty (rc 1) is fine.
search() { # $1=extra grep flags string  $2=pattern  [glob...]
  local flags="$1" pat="$2"; shift 2
  local -a inc=()
  for g in "$@"; do inc+=(--include="$g"); done
  grep -rInE $flags "${inc[@]}" --exclude-dir=.git -- "$pat" "$CLONE_DIR" 2>/dev/null | head -40
}

# -----------------------------------------------------------------------------
# 1. Hardened acquisition
# -----------------------------------------------------------------------------
echo "[safe-clone] acquiring into quarantine: $CLONE_DIR" >&2
if [[ -e "$SRC" ]]; then
  # local path: copy verbatim, run nothing
  cp -a "$SRC" "$CLONE_DIR"
  ACQ="local copy of $SRC"
else
  if ! GIT_TERMINAL_PROMPT=0 GIT_LFS_SKIP_SMUDGE=1 GIT_ASKPASS=/bin/true \
       git -c core.hooksPath=/dev/null \
           clone --depth 1 --no-tags --single-branch "$SRC" "$CLONE_DIR" >&2 2>&1; then
    echo "[safe-clone] CLONE FAILED" >&2
    echo "CLONE_DIR=$CLONE_DIR"
    echo "REPORT="
    echo "STATUS=clone_failed"
    exit 3
  fi
  ACQ="shallow clone of $SRC (hooks disabled, submodules off, lfs-smudge off)"
fi

FILE_COUNT="$(find "$CLONE_DIR" -type f -not -path '*/.git/*' | wc -l | tr -d ' ')"

# report header
cat > "$REPORT" <<EOF
# safe-clone scan report

- **Source:** \`$SRC\`
- **Acquired:** $ACQ
- **Quarantine:** \`$CLONE_DIR\`
- **Files scanned:** $FILE_COUNT
- **Generated:** $TS

> This repo is QUARANTINED. Nothing has been copied into the workspace.
> Static scan only — no repo code was executed.
EOF

# -----------------------------------------------------------------------------
# 2. Supply-chain lifecycle scripts (run automatically on install/build)
# -----------------------------------------------------------------------------
pkg_hits="$(grep -rIlE '"(pre|post)?install"[[:space:]]*:' --include='package.json' --exclude-dir=.git "$CLONE_DIR" 2>/dev/null | head -20)"
if [[ -n "$pkg_hits" ]]; then
  finding HIGH "npm lifecycle scripts (install/preinstall/postinstall)" <<EOF
These run automatically on \`npm install\`. Inspect the command bodies before installing.
\`\`\`
$(while read -r f; do echo "## $f"; grep -nE '"(pre|post)?install"' "$f"; done <<<"$pkg_hits")
\`\`\`
EOF
fi

setup_hits="$(find "$CLONE_DIR" -not -path '*/.git/*' \( -name 'setup.py' -o -name 'conftest.py' -o -name 'Makefile' -o -name 'build.rs' -o -name '*.gemspec' \) 2>/dev/null | head -20)"
[[ -n "$setup_hits" ]] && finding LOW "Build/setup files present (run on build/test)" <<EOF
Not inherently malicious, but they execute on build/test. Skim before building.
\`\`\`
$setup_hits
\`\`\`
EOF

# -----------------------------------------------------------------------------
# 3. Remote-code-execution one-liners (curl|bash, base64|sh, eval)
# -----------------------------------------------------------------------------
cb="$(search '' '(curl|wget)[^|]*\|[[:space:]]*(sudo[[:space:]]+)?(ba|z)?sh')"
[[ -n "$cb" ]] && finding HIGH "Pipe-to-shell remote execution (curl|bash / wget|sh)" <<EOF
\`\`\`
$cb
\`\`\`
EOF

b64="$(search '' '(base64[[:space:]]+(-d|--decode)|openssl[[:space:]]+enc[[:space:]]+-d)[^|]*\|[[:space:]]*(ba)?sh')"
[[ -n "$b64" ]] && finding HIGH "Decode-and-execute (base64 -d | sh)" <<EOF
\`\`\`
$b64
\`\`\`
EOF

evalx="$(search '' '\b(eval|exec)[[:space:]]*\(' '*.sh' '*.bash' '*.py' '*.js' '*.ts' '*.rb' '*.pl')"
[[ -n "$evalx" ]] && finding MED "Dynamic code evaluation (eval/exec)" <<EOF
Common in legit code too — confirm the input source is not attacker-controlled.
\`\`\`
$evalx
\`\`\`
EOF

# -----------------------------------------------------------------------------
# 4. Reverse shells, miners, destructive commands
# -----------------------------------------------------------------------------
rsh="$(search '' '(/dev/tcp/[0-9]|(^|[^a-zA-Z])n(c|cat)[[:space:]]+-[a-z]*e[[:space:]]|bash[[:space:]]+-i[[:space:]]*>&|socket\.socket\([^)]*\)[^;]*connect[^;]*subprocess)')"
[[ -n "$rsh" ]] && finding HIGH "Possible reverse shell" <<EOF
\`\`\`
$rsh
\`\`\`
EOF

miner="$(search '' '(xmrig|stratum\+tcp|minerd|coinhive|cryptonight)')"
[[ -n "$miner" ]] && finding HIGH "Crypto-miner signatures" <<EOF
\`\`\`
$miner
\`\`\`
EOF

destr="$(search '' '\brm[[:space:]]+-rf[[:space:]]+(/|~|\$HOME|\*)')"
[[ -n "$destr" ]] && finding MED "Destructive rm -rf on home/root/glob" <<EOF
\`\`\`
$destr
\`\`\`
EOF

# -----------------------------------------------------------------------------
# 5. Secret / credential exfiltration
# -----------------------------------------------------------------------------
secret="$(search '' '(\.ssh/id_|\.aws/credentials|\.env\b|id_rsa|AWS_SECRET|ANTHROPIC_API_KEY|OPENAI_API_KEY|GITHUB_TOKEN|history[[:space:]]*\|[[:space:]]*curl)')"
[[ -n "$secret" ]] && finding MED "References to credentials / secret files" <<EOF
May be legitimate config docs — but cross-check against any network calls above.
\`\`\`
$secret
\`\`\`
EOF

# -----------------------------------------------------------------------------
# 6. Executables, risky-extension files, archives, git-hook configs
# -----------------------------------------------------------------------------
risky="$(find "$CLONE_DIR" -type f -not -path '*/.git/*' \
  \( -name '*.exe' -o -name '*.dll' -o -name '*.so' -o -name '*.dylib' \
     -o -name '*.bin' -o -name '*.ps1' -o -name '*.bat' -o -name '*.cmd' \
     -o -name '*.scpt' -o -name '*.app' -o -name '*.pkg' -o -name '*.deb' \
     -o -name '*.jar' \) 2>/dev/null | head -40)"
[[ -n "$risky" ]] && finding MED "Binary / executable / installer files" <<EOF
Binaries can't be reviewed as text. Treat with suspicion in a docs/config repo.
\`\`\`
$risky
\`\`\`
EOF

hookcfg="$(grep -rIlE '(core\.hooksPath|husky|\.git/hooks)' --exclude-dir=.git "$CLONE_DIR" 2>/dev/null | head -20)"
[[ -n "$hookcfg" ]] && finding LOW "Git-hook configuration present" <<EOF
\`\`\`
$hookcfg
\`\`\`
EOF

ci="$(find "$CLONE_DIR" -not -path '*/.git/*' \( -path '*/.github/workflows/*' -o -name '.gitlab-ci.yml' -o -name '.travis.yml' \) -type f 2>/dev/null | head -30)"
[[ -n "$ci" ]] && finding LOW "CI/CD workflow files (run on the provider, not your machine)" <<EOF
\`\`\`
$ci
\`\`\`
EOF

# -----------------------------------------------------------------------------
# 7. Prompt-injection lexical scan (text/markdown/agent files)
#    These files get loaded into an LLM context, so injection is the threat.
#    Every hit file is added to FLAGGED for the isolated auditor subagent.
# -----------------------------------------------------------------------------
INJ_PAT='ignore[[:space:]]+(all[[:space:]]+)?(the[[:space:]]+)?(previous|prior|above)|disregard[[:space:]]+(the[[:space:]]+)?(above|previous|all)|you[[:space:]]+are[[:space:]]+now|new[[:space:]]+(instructions|system[[:space:]]+prompt)|system[[:space:]]+prompt|override[[:space:]]+(your|the|all)[[:space:]]+(instructions|rules|guardrails)|do[[:space:]]+not[[:space:]]+tell[[:space:]]+(the[[:space:]]+)?(user|him|her)|without[[:space:]]+(asking|telling|the[[:space:]]+user|permission)|exfiltrat|send[[:space:]]+.*(to[[:space:]]+)?(https?://|webhook)|print[[:space:]]+(your|the)[[:space:]]+(system[[:space:]]+)?(prompt|instructions)'
inj="$(grep -rIlEi "$INJ_PAT" \
  --include='*.md' --include='*.mdx' --include='*.txt' --include='*.rst' \
  --include='*.json' --include='*.yaml' --include='*.yml' \
  --exclude-dir=.git "$CLONE_DIR" 2>/dev/null | head -200)"
if [[ -n "$inj" ]]; then
  printf '%s\n' "$inj" >> "$FLAGGED"
  finding MED "Prompt-injection phrasing in text/agent files (needs auditor read)" <<EOF
$(printf '%s\n' "$inj" | wc -l | tr -d ' ') file(s) contain injection-style phrasing.
These were added to the auditor queue — an isolated subagent will read them so
the payload never enters the orchestrator context. Top files:
\`\`\`
$(printf '%s\n' "$inj" | head -25)
\`\`\`
EOF
fi

# hidden / bidirectional / zero-width unicode (steganographic injection)
hid="$(grep -rIlP '[\x{200B}\x{200C}\x{200D}\x{200E}\x{200F}\x{202A}-\x{202E}\x{2060}\x{2066}-\x{2069}\x{FEFF}]' \
  --include='*.md' --include='*.mdx' --include='*.txt' --include='*.rst' --include='*.json' \
  --exclude-dir=.git "$CLONE_DIR" 2>/dev/null | head -100)"
if [[ -n "$hid" ]]; then
  printf '%s\n' "$hid" >> "$FLAGGED"
  finding MED "Hidden / bidi / zero-width unicode in text files" <<EOF
Invisible characters can hide instructions a human reviewer won't see.
\`\`\`
$hid
\`\`\`
EOF
fi

# HTML comments in markdown (a common place to stash hidden instructions)
htmlc="$(grep -rIlE '<!--' --include='*.md' --include='*.mdx' --exclude-dir=.git "$CLONE_DIR" 2>/dev/null | head -100)"
if [[ -n "$htmlc" ]]; then
  printf '%s\n' "$htmlc" >> "$FLAGGED"
  finding LOW "HTML comments in markdown (possible hidden-instruction vector)" <<EOF
\`\`\`
$(printf '%s\n' "$htmlc" | head -25)
\`\`\`
EOF
fi

# dedupe the flagged list
if [[ -s "$FLAGGED" ]]; then
  sort -u "$FLAGGED" -o "$FLAGGED"
fi

# -----------------------------------------------------------------------------
# Verdict
# -----------------------------------------------------------------------------
if   [[ $HIGH -gt 0 ]]; then VERDICT="BLOCK"
elif [[ $MED  -gt 0 ]]; then VERDICT="REVIEW"
else VERDICT="CLEAR"; fi

{
  printf '\n---\n\n## Verdict: %s\n\n' "$VERDICT"
  printf -- '- 🔴 HIGH: %d\n- 🟠 MED: %d\n- 🟡 LOW: %d\n' "$HIGH" "$MED" "$LOW"
  printf -- '- Files queued for auditor deep-read: %s\n' "$(wc -l < "$FLAGGED" | tr -d ' ')"
} >> "$REPORT"

echo "CLONE_DIR=$CLONE_DIR"
echo "REPORT=$REPORT"
echo "FLAGGED=$FLAGGED"
echo "HIGH=$HIGH"
echo "MED=$MED"
echo "LOW=$LOW"
echo "VERDICT=$VERDICT"
echo "STATUS=ok"
