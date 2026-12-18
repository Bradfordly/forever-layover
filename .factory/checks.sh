#!/usr/bin/env bash
# Proves a branch is good. Runs from the job's worktree; all paths are relative to it.
set -euo pipefail

mapfile -t lua_files < <(git ls-files -co --exclude-standard -- '*.lua')
mapfile -t toc_files < <(git ls-files -co --exclude-standard -- '*.toc')

# Every file a .toc lists must exist.
for toc in "${toc_files[@]}"; do
  dir=$(dirname "$toc")
  while IFS= read -r line || [ -n "$line" ]; do
    line=${line%$'\r'}
    line="${line#"${line%%[![:space:]]*}"}"
    [[ -z $line || $line == \#* ]] && continue
    path="$dir/${line//\\//}"
    [ -f "$path" ] || { echo "$toc lists missing file: $line" >&2; exit 1; }
  done < "$toc"
done

# Lint Lua sources (WoW: Forever runs Lua 5.1).
if [ "${#lua_files[@]}" -gt 0 ]; then
  command -v luacheck >/dev/null || { echo "luacheck is required: luarocks install luacheck" >&2; exit 1; }
  luacheck --std lua51 --no-color -- "${lua_files[@]}"
fi

# Run unit tests when the repo has them.
if [ -d spec ]; then
  command -v busted >/dev/null || { echo "busted is required: luarocks install busted" >&2; exit 1; }
  busted --lua=lua5.1 spec
fi

echo "checks passed (${#lua_files[@]} lua, ${#toc_files[@]} toc)"
