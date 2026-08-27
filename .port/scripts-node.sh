#!/usr/bin/env bash
# Port skills/poteto-mode/scripts from bun to node 24 in a port tree.
# cursor/ keeps bun untouched.
#
#   bash .port/scripts-node.sh claude
#   bash .port/scripts-node.sh codex
set -euo pipefail

FLOW="${1:?usage: scripts-node.sh <claude|codex>}"
ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT/$FLOW/skills/poteto-mode/scripts"

# --- shebangs ---
sed -i '1s|^#!/usr/bin/env bun$|#!/usr/bin/env node|' orch/orch.ts watch-pr/watch-pr

# --- bun-only globals ---
sed -i 's|import\.meta\.dir\b|import.meta.dirname|g' orch/orch.test.ts

# --- test imports: node:test for the runner, local shim for expect ---
sed -i '1s|^import { afterEach, describe, expect, it } from "bun:test";$|import { afterEach, describe, it } from "node:test";\nimport { expect } from "../expect.ts";|' orch/orch.test.ts
for f in watch-pr/cli.test.ts watch-pr/github.test.ts watch-pr/policy.test.ts; do
  sed -i '1s|^import { describe, expect, it } from "bun:test";$|import { describe, it } from "node:test";\nimport { expect } from "../expect.ts";|' "$f"
done

# --- bootstrap.ts: Bun.spawnSync and bun's own execPath have no node analogue,
#     so this file is rewritten rather than patched. Same contract: install once,
#     cache an install key, re-exec so the caller runs with deps present.
cat > bootstrap.ts <<'TS'
import { createHash } from "node:crypto";
import { spawnSync } from "node:child_process";
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";

const scriptsDirectory = import.meta.dirname;
const nodeModulesDirectory = join(scriptsDirectory, "node_modules");
const commanderPackagePath = join(
  nodeModulesDirectory,
  "commander",
  "package.json"
);
const installKeyPath = join(
  nodeModulesDirectory,
  ".poteto-mode-tools-install-key"
);
const npmCommand = process.platform === "win32" ? "npm.cmd" : "npm";

function currentInstallKey(): string {
  return createHash("sha256")
    .update(readFileSync(join(scriptsDirectory, "package.json")))
    .update("\0")
    .update(readFileSync(join(scriptsDirectory, "package-lock.json")))
    .digest("hex");
}

export function ensureDependenciesInstalled(): void {
  const installKey = currentInstallKey();
  if (
    existsSync(commanderPackagePath) &&
    existsSync(installKeyPath) &&
    readFileSync(installKeyPath, "utf8").trim() === installKey
  ) {
    return;
  }

  // shell: true on Windows because node refuses to spawn a .cmd directly.
  const result = spawnSync(npmCommand, ["ci"], {
    cwd: scriptsDirectory,
    encoding: "utf8",
    shell: process.platform === "win32",
  });
  if (result.status !== 0) {
    if (result.stdout) process.stdout.write(result.stdout);
    if (result.stderr) process.stderr.write(result.stderr);
    throw new Error(`npm ci exited with status ${result.status}`);
  }
  if (!existsSync(commanderPackagePath)) {
    throw new Error("npm ci completed without installing commander");
  }

  writeFileSync(installKeyPath, `${installKey}\n`);

  const restarted = spawnSync(process.execPath, process.argv.slice(1), {
    cwd: process.cwd(),
    env: process.env,
    stdio: "inherit",
  });
  process.exit(restarted.status ?? 1);
}
TS

# --- package.json / tsconfig ---
python - <<'PY'
import json, pathlib
p = pathlib.Path("package.json")
m = json.loads(p.read_text(encoding="utf-8"))
m["name"] = "@pstack/poteto-mode-tools"
m["scripts"]["test"] = 'node --test "orch/*.test.ts" "watch-pr/*.test.ts"'
dev = m.get("devDependencies", {})
dev.pop("bun-types", None)
dev["@types/node"] = "latest"
m["devDependencies"] = dev
p.write_text(json.dumps(m, indent=2) + "\n", encoding="utf-8")
PY
sed -i 's|"types": \["bun-types"\]|"types": ["node"]|' watch-pr/tsconfig.json
rm -f bun.lock

echo "$FLOW scripts ported to node"

# --- Node's strip-only TypeScript mode cannot erase a parameter property
#     (it needs a real transform), and store.ts has exactly one. Declaring the
#     field explicitly keeps the scripts runnable under plain `node`, with no
#     --experimental-transform-types flag on every entry point.
#     Done in python with \r?\n, because this tree is checked out CRLF under
#     core.autocrlf=true and a \n-only pattern silently matches nothing.
python - <<'PY'
import pathlib, re, sys

path = pathlib.Path("orch/store.ts")
text = path.read_text(encoding="utf-8", newline="")
eol = "\r\n" if "\r\n" in text else "\n"
pattern = re.compile(
    r"  public constructor\(\r?\n"
    r"    message: string,\r?\n"
    r"    public readonly output\?: NotFoundOutput\r?\n"
    r"  \) \{\r?\n"
    r"    super\(message\);\r?\n"
    r"  \}"
)
replacement = eol.join([
    "  public readonly output?: NotFoundOutput;",
    "",
    "  public constructor(message: string, output?: NotFoundOutput) {",
    "    super(message);",
    "    this.output = output;",
    "  }",
])
new, n = pattern.subn(replacement.replace("\n", eol), text)
if n == 0 and "public readonly output?: NotFoundOutput;" not in text:
    sys.exit("store.ts: parameter property pattern did not match")
if n:
    path.write_text(new, encoding="utf-8", newline="")
PY
grep -q 'public readonly output?: NotFoundOutput;' orch/store.ts || { echo "FAILED: store.ts parameter property not rewritten" >&2; exit 1; }

echo "$FLOW store.ts parameter property rewritten"

# --- orch.test.ts also calls Bun.spawnSync / Bun.spawn directly. Node's
#     signature is (cmd, args) with .status rather than (argv) with .exitCode.
python - <<'PY'
import pathlib, re, sys

path = pathlib.Path("orch/orch.test.ts")
text = path.read_text(encoding="utf-8", newline="")
before = text

# import child_process next to the other node: imports
if "spawnSync" not in text.split("\n\n")[0]:
    text = text.replace(
        'import { expect } from "../expect.ts";',
        'import { expect } from "../expect.ts";\nimport { spawn, spawnSync } from "node:child_process";',
        1,
    )

text = text.replace(
    'Bun.spawnSync(["git", "-C", repo, ...args])',
    'spawnSync("git", ["-C", repo, ...args])',
)
text = text.replace(
    "Bun.spawnSync([process.execPath, SCRIPT, ...args], { env })",
    "spawnSync(process.execPath, [SCRIPT, ...args], { env })",
)
# Bun's result.exitCode -> node's result.status
text = re.sub(r"\bresult\.exitCode\b", "result.status", text)

# A short-lived process whose pid is dead by the time the lock is read.
text = text.replace(
    'const exited = Bun.spawn(["true"]);\n    await exited.exited;',
    "const exited = spawn(process.execPath, [\"-e\", \"\"]);\n    await new Promise((resolve) => exited.on(\"exit\", resolve));",
)
text = text.replace(
    'const exited = Bun.spawn(["true"]);\r\n    await exited.exited;',
    "const exited = spawn(process.execPath, [\"-e\", \"\"]);\r\n    await new Promise((resolve) => exited.on(\"exit\", resolve));",
)

if "Bun." in text:
    sys.exit("orch.test.ts still references Bun.*: " + \
             ", ".join(sorted(set(re.findall(r"Bun\.\w+", text)))))
if text != before:
    path.write_text(text, encoding="utf-8", newline="")
PY
! grep -q 'Bun\.' orch/orch.test.ts || { echo "FAILED: Bun.* left in orch.test.ts" >&2; exit 1; }

echo "$FLOW Bun.spawn* ported to node:child_process"

# --- The fake-`gt` fixture is POSIX-only: it joins PATH with ":" and writes an
#     extension-less bash script. Neither works on Windows, so those two tests
#     fail there regardless of runtime. Use path.delimiter and add a .cmd shim
#     that forwards to bash, which keeps POSIX behavior byte-identical.
python - <<'PY'
import pathlib, sys

path = pathlib.Path("orch/orch.test.ts")
text = path.read_text(encoding="utf-8", newline="")
before = text

text = text.replace(
    '  await chmod(gt, 0o755);',
    '  await chmod(gt, 0o755);\n'
    '  if (process.platform === "win32") {\n'
    '    // Windows cannot exec an extension-less bash script; forward to bash.\n'
    '    await writeFile(`${gt}.cmd`, `@echo off\r\nbash "%~dp0gt" %*\r\n`);\n'
    '  }',
    1,
)
text = text.replace(
    'process.env.PATH = `${bin}:${originalPath ?? ""}`;',
    'process.env.PATH = `${bin}${delimiter}${originalPath ?? ""}`;',
    1,
)
if "delimiter" in text and "delimiter," not in text and 'import { delimiter' not in text:
    # add delimiter to the existing node:path import
    for spec in ('import { join } from "node:path";', 'import { join, realpathSync } from "node:path";'):
        if spec in text:
            text = text.replace(spec, spec.replace("{ ", "{ delimiter, "), 1)
            break
    else:
        text = text.replace(
            'import { spawn, spawnSync } from "node:child_process";',
            'import { spawn, spawnSync } from "node:child_process";\nimport { delimiter } from "node:path";',
            1,
        )

if 'process.env.PATH = `${bin}:' in text:
    sys.exit("orch.test.ts: PATH delimiter not patched")
if text != before:
    path.write_text(text, encoding="utf-8", newline="")
PY

echo "$FLOW fake-gt fixture made cross-platform"
