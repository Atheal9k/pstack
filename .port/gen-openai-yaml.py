#!/usr/bin/env python3
"""Generate codex/skills/<name>/agents/openai.yaml for every skill.

Codex's plugin validator requires interface.display_name and
interface.short_description on every skill agent manifest, so a policy-only
file is not enough. Skills that carried disable-model-invocation: true on
Cursor also get policy.allow_implicit_invocation: false, which is the exact
Codex analog (explicit $skill still works; implicit context injection stops).
"""

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
CURSOR = ROOT / "cursor" / "skills"
CODEX = ROOT / "codex" / "skills"

DISPLAY_OVERRIDES = {
    "poteto-mode": ("Poteto Mode", "Rigorous agent style with 23 task playbooks"),
    "tdd": ("TDD", "Test-driven loop for a new behavior"),
    "typescript-best-practices": ("TypeScript Best Practices", "Type-level patterns for safer TypeScript"),
}


def frontmatter(path: pathlib.Path) -> dict[str, str]:
    text = path.read_text(encoding="utf-8")
    m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
    if not m:
        return {}
    out: dict[str, str] = {}
    for line in m.group(1).splitlines():
        km = re.match(r"^([a-z0-9-]+):\s*(.*)$", line)
        if km:
            out[km.group(1)] = km.group(2).strip().strip('"')
    return out


def display_name(slug: str) -> str:
    if slug.startswith("principle-"):
        rest = slug[len("principle-"):].replace("-", " ").title()
        return f"Principle: {rest}"
    return slug.replace("-", " ").title()


def short_description(desc: str, limit: int = 64) -> str:
    # First sentence, then trim to the last whole word inside the limit.
    desc = re.sub(r"\s+", " ", desc).strip()
    desc = re.sub(r"^\**", "", desc)
    first = re.split(r"(?<=[.!?])\s+", desc)[0].rstrip(".")
    if len(first) <= limit:
        return first
    cut = first[:limit].rsplit(" ", 1)[0]
    return cut.rstrip(",;:")


def yaml_quote(value: str) -> str:
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'


def main() -> int:
    written = explicit_only = 0
    for skill_dir in sorted(CODEX.iterdir()):
        if not skill_dir.is_dir():
            continue
        slug = skill_dir.name
        fm = frontmatter(skill_dir / "SKILL.md")
        desc = fm.get("description", "")
        if not desc:
            print(f"error: {slug} has no description", file=sys.stderr)
            return 1

        name, short = DISPLAY_OVERRIDES.get(slug, (display_name(slug), short_description(desc)))

        # Explicit-only status comes from the untouched Cursor copy, since the
        # key is stripped from the Codex frontmatter.
        cursor_fm = frontmatter(CURSOR / slug / "SKILL.md")
        explicit = cursor_fm.get("disable-model-invocation") == "true"

        lines = [
            "interface:",
            f"  display_name: {yaml_quote(name)}",
            f"  short_description: {yaml_quote(short)}",
            f'  default_prompt: "Use ${slug} for this."',
        ]
        if explicit:
            lines += ["policy:", "  allow_implicit_invocation: false"]
            explicit_only += 1

        out = skill_dir / "agents" / "openai.yaml"
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text("\n".join(lines) + "\n", encoding="utf-8")
        written += 1

    print(f"wrote {written} openai.yaml files, {explicit_only} explicit-invocation-only")
    return 0


if __name__ == "__main__":
    sys.exit(main())
