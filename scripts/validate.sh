#!/usr/bin/env bash
# Validates plugin/marketplace manifests and skill/command frontmatter.
# Run locally: ./scripts/validate.sh
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

errors=0

err() { echo "ERROR: $*" >&2; errors=$((errors+1)); }
ok()  { echo "OK: $*"; }

# 1. JSON manifests
plugin_ok=true
market_ok=true
for f in .claude-plugin/plugin.json .claude-plugin/marketplace.json; do
  if [ ! -f "$f" ]; then
    err "missing $f"
    [ "$f" = ".claude-plugin/plugin.json" ] && plugin_ok=false
    [ "$f" = ".claude-plugin/marketplace.json" ] && market_ok=false
    continue
  fi
  if ! jq . "$f" >/dev/null 2>&1; then
    err "$f is not valid JSON"
    [ "$f" = ".claude-plugin/plugin.json" ] && plugin_ok=false
    [ "$f" = ".claude-plugin/marketplace.json" ] && market_ok=false
    continue
  fi
  ok "$f parses"
done

# 2. plugin.json required fields
if $plugin_ok; then
  for key in name description version license; do
    val=$(jq -r --arg k "$key" '.[$k] // empty' .claude-plugin/plugin.json)
    if [ -z "$val" ]; then
      err "plugin.json missing required field: $key"
    else
      ok "plugin.json.$key = $val"
    fi
  done
fi

# 3. marketplace.json plugin name matches plugin.json
if $plugin_ok && $market_ok; then
  pname=$(jq -r .name .claude-plugin/plugin.json)
  mname=$(jq -r '.plugins[0].name' .claude-plugin/marketplace.json)
  if [ "$pname" != "$mname" ]; then
    err "plugin.json.name ($pname) != marketplace.json.plugins[0].name ($mname)"
  else
    ok "plugin/marketplace names match: $pname"
  fi
fi

# 4. Skill frontmatter (name + description required)
for skill_md in skills/*/SKILL.md; do
  if [ ! -f "$skill_md" ]; then continue; fi
  # Extract frontmatter block
  fm=$(awk 'NR==1 && /^---$/ {in_fm=1; next}
            in_fm && /^---$/ {exit}
            in_fm {print}' "$skill_md")
  if [ -z "$fm" ]; then
    err "$skill_md has no frontmatter"; continue
  fi
  missing=0
  for key in name description; do
    if ! printf '%s\n' "$fm" | grep -q "^${key}:"; then
      err "$skill_md frontmatter missing: $key"; missing=1
    fi
  done
  [ "$missing" -eq 0 ] && ok "$skill_md frontmatter ok"
done

# 5. Command shim frontmatter (description required)
for cmd_md in commands/*.md; do
  if [ ! -f "$cmd_md" ]; then continue; fi
  fm=$(awk 'NR==1 && /^---$/ {in_fm=1; next}
            in_fm && /^---$/ {exit}
            in_fm {print}' "$cmd_md")
  if [ -z "$fm" ]; then
    err "$cmd_md has no frontmatter"; continue
  fi
  missing=0
  if ! printf '%s\n' "$fm" | grep -q "^description:"; then
    err "$cmd_md frontmatter missing: description"; missing=1
  fi
  [ "$missing" -eq 0 ] && ok "$cmd_md frontmatter ok"
done

# 6. README mentions the install commands
if ! grep -q "/plugin marketplace add" README.md; then
  err "README.md missing plugin install command"
else
  ok "README.md has plugin install command"
fi

if [ "$errors" -gt 0 ]; then
  echo ""
  echo "FAILED with $errors error(s)"
  exit 1
fi
echo ""
echo "ALL CHECKS PASSED"
