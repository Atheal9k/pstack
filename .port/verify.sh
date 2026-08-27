#!/usr/bin/env bash
# Cross-flow verification. Fails loudly on any contamination between flows.
set -uo pipefail
cd "$(dirname "$0")/.."

fails=0
check() { # check <label> <expected-count> <actual-count>
  if [ "$2" = "$3" ]; then
    printf '  ok    %-52s %s\n' "$1" "$3"
  else
    printf '  FAIL  %-52s got %s want %s\n' "$1" "$3" "$2"
    fails=$((fails + 1))
  fi
}
# Contamination greps cover shipped skill/agent content only. READMEs
# legitimately name the other platforms in their comparison tables, and
# node_modules is vendored third-party code.
count() {
  grep -rE "$2" "$1" 2>/dev/null | grep -v '/node_modules/' | grep -v '/README\.md:' | wc -l | tr -d ' '
}

echo "== structure =="
check "skills in each flow (cursor)" 44 "$(ls -d cursor/skills/*/ 2>/dev/null | wc -l | tr -d ' ')"
check "skills in each flow (claude)" 44 "$(ls -d claude/skills/*/ 2>/dev/null | wc -l | tr -d ' ')"
check "skills in each flow (codex)"  44 "$(ls -d codex/skills/*/ 2>/dev/null | wc -l | tr -d ' ')"
check "claude agents (.md)"           2 "$(ls claude/agents/*.md 2>/dev/null | wc -l | tr -d ' ')"
check "codex agent roles (.toml)"     2 "$(ls codex/agents/*.toml 2>/dev/null | wc -l | tr -d ' ')"
check "codex openai.yaml files"      44 "$(ls codex/skills/*/agents/openai.yaml 2>/dev/null | wc -l | tr -d ' ')"
check "codex explicit-only policies" 39 "$(grep -l 'allow_implicit_invocation: false' codex/skills/*/agents/openai.yaml 2>/dev/null | wc -l | tr -d ' ')"
check "cursor explicit-only (source)" 39 "$(grep -l '^disable-model-invocation: true$' cursor/skills/*/SKILL.md 2>/dev/null | wc -l | tr -d ' ')"
check "claude explicit-only (kept)"  39 "$(grep -l '^disable-model-invocation: true$' claude/skills/*/SKILL.md 2>/dev/null | wc -l | tr -d ' ')"

echo "== claude/ has no Cursor leftovers =="
for p in '\.cursor' 'cursor-team-kit' 'generalPurpose' 'grok-4\.6' 'gpt-5\.6' 'fable-5' 'opus-5-thinking' \
         'is_background' 'pstack-models\.mdc' 'Comment Sicko' '`Task`' 'environment: "cloud"' \
         'cloud_base_branch' '/deslop' '/goal' 'agent-transcripts' 'benny' 'bun:test' 'Bun\.'; do
  check "claude: $p" 0 "$(count claude "$p")"
done
check "claude: AskQuestion not AskUserQuestion" 0 \
  "$(grep -rE 'AskQuestion' claude 2>/dev/null | grep -v 'AskUserQuestion' | grep -v '/node_modules/' | grep -v '/README\.md:' | wc -l | tr -d ' ')"

# Sanity-check the checker itself: count() must actually find a known string.
check "count() is not a no-op (finds 'poteto' in claude)" 1 \
  "$([ "$(count claude 'poteto')" -gt 0 ] && echo 1 || echo 0)"

echo "== codex/ has no Cursor or Claude leftovers =="
for p in '\.cursor' '\.claude' 'CLAUDE_PLUGIN_ROOT' 'cursor-team-kit' 'generalPurpose' 'grok-4\.6' \
         'fable-5' 'opus-5-thinking' 'is_background' 'subagent_type' 'disable-model-invocation' \
         'Comment Sicko' '`Task`' 'environment: "cloud"' 'cloud_base_branch' '/deslop' '/goal' \
         'agent-transcripts' 'benny' 'bun:test' 'Bun\.'; do
  check "codex: $p" 0 "$(count codex "$p")"
done

echo "== cursor/ untouched =="
check "cursor: still has .cursor-plugin manifest" 1 "$(ls cursor/.cursor-plugin/plugin.json 2>/dev/null | wc -l | tr -d ' ')"
check "cursor: benny intact"                      1 "$(ls -d cursor/automations/benny 2>/dev/null | wc -l | tr -d ' ')"
check "cursor: bun still referenced (unported)"    1 "$([ "$(count cursor 'bun')" -gt 0 ] && echo 1 || echo 0)"
check "cursor: no port-only artifacts"            0 "$(count cursor 'pstack:|allow_implicit_invocation|CLAUDE_PLUGIN_ROOT')"

echo "== manifests parse =="
python - <<'PY'
import json, sys, pathlib
ok = True
for f in ["claude/.claude-plugin/plugin.json", ".claude-plugin/marketplace.json",
          "codex/.codex-plugin/plugin.json", ".agents/plugins/marketplace.json"]:
    try:
        json.loads(pathlib.Path(f).read_text(encoding="utf-8"))
        print(f"  ok    {f}")
    except Exception as exc:
        print(f"  FAIL  {f}: {exc}"); ok = False
try:
    import tomllib
    for f in sorted(pathlib.Path("codex/agents").glob("*.toml")):
        d = tomllib.loads(f.read_text(encoding="utf-8"))
        missing = {"name", "description", "developer_instructions"} - set(d)
        if missing:
            print(f"  FAIL  {f}: missing {sorted(missing)}"); ok = False
        else:
            print(f"  ok    {f}")
except ImportError:
    print("  skip  tomllib unavailable")
try:
    import yaml
    bad = [str(f) for f in pathlib.Path("codex/skills").glob("*/agents/openai.yaml")
           if not isinstance(yaml.safe_load(f.read_text(encoding="utf-8")).get("interface"), dict)]
    print(f"  ok    44 openai.yaml have an interface block" if not bad else f"  FAIL  {bad[:3]}")
    ok = ok and not bad
except ImportError:
    print("  skip  pyyaml unavailable")
sys.exit(0 if ok else 1)
PY
[ $? -ne 0 ] && fails=$((fails + 1))

echo "== frontmatter sanity =="
bad=0
for f in claude/skills/*/SKILL.md codex/skills/*/SKILL.md; do
  dir=$(basename "$(dirname "$f")")
  name=$(awk -F': *' '/^name: /{print $2; exit}' "$f" | tr -d '"')
  [ "$name" = "$dir" ] || { echo "  FAIL  $f: name '$name' != dir '$dir'"; bad=$((bad + 1)); }
  awk '/^---$/{c++;next} c==1 && /^description: */{found=1} END{exit !found}' "$f" \
    || { echo "  FAIL  $f: no description"; bad=$((bad + 1)); }
done
check "skill name matches directory, description present" 0 "$bad"

# An unquoted description containing ": " parses as a YAML mapping and the whole
# frontmatter block is silently dropped at load time. Parse every block for real.
python - <<'PY'
import pathlib, re, sys
try:
    import yaml
except ImportError:
    print("  skip  pyyaml unavailable"); sys.exit(0)
bad = []
for f in sorted(list(pathlib.Path(".").glob("*/skills/*/SKILL.md")) +
                list(pathlib.Path(".").glob("*/agents/*.md"))):
    text = f.read_text(encoding="utf-8")
    m = re.match(r"^---\r?\n(.*?)\r?\n---", text, re.S)
    if not m:
        bad.append(f"{f}: no frontmatter block"); continue
    try:
        data = yaml.safe_load(m.group(1))
    except yaml.YAMLError as exc:
        bad.append(f"{f}: {str(exc).splitlines()[0]}"); continue
    if not isinstance(data, dict) or "name" not in data:
        bad.append(f"{f}: frontmatter is not a mapping with a name")
for b in bad:
    print(f"  FAIL  {b}")
print(f"  ok    all frontmatter blocks parse as YAML" if not bad else f"  {len(bad)} bad block(s)")
sys.exit(1 if bad else 0)
PY
[ $? -ne 0 ] && fails=$((fails + 1))

echo
if [ "$fails" -eq 0 ]; then echo "ALL CHECKS PASSED"; else echo "$fails CHECK(S) FAILED"; exit 1; fi
