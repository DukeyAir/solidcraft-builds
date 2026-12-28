"""merge_locale.py <file>: resolves a conflict in a flat JSON string table during a rebase.

Keeps upstream's table (stage 2) and adds the keys the replayed commit added (stage 3 against
stage 1). Fails if that commit changed or removed keys, or upstream has another value for one."""
import json
import subprocess
import sys

path = sys.argv[1]


def stage(n):
    return json.loads(subprocess.run(["git", "show", f":{n}:{path}"], check=True, capture_output=True).stdout)


base, upstream, own = stage(1), stage(2), stage(3)
if any(own.get(k) != v for k, v in base.items()):
    sys.exit(f"{path}: the commit changes existing entries")
added = {k: v for k, v in own.items() if k not in base}
if any(upstream.get(k, v) != v for k, v in added.items()):
    sys.exit(f"{path}: upstream has another text for one of the new keys")
merged = upstream | added
if list(upstream) == sorted(upstream):
    merged = dict(sorted(merged.items()))
with open(path, "w", encoding="utf-8") as f:
    json.dump(merged, f, ensure_ascii=False, indent=2)
    f.write("\n")
