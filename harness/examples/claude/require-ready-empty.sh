#!/usr/bin/env bash
# Stop hook:
# 親セッションが `_orders/READY.md` の「すぐ出せる族(状態 ready)」を残したままターンを終えるのを防ぐ
# (2026-10-19 ユーザー指示、G4 親 S40。規約は別テーマの CLAUDE.md §4 と起動プロンプト)。
# 本体は require_ready.py(ヒアドキュメント禁止の規則に合わせて別ファイル)。
#
# 検査するのは `_orders/.ready_owner` にこのセッションの session_id が書かれ、旗ファイル `_orders/NO_NEW_ORDERS` が無いときだけ。
# 脱出口: CLAUDE_SKIP_READY_CHECK=1。Python が見つからないときは素通り。
set -uo pipefail
export PYTHONIOENCODING=utf-8
export PYTHONUTF8=1

[ "${CLAUDE_SKIP_READY_CHECK:-}" = "1" ] && exit 0

input=$(cat 2>/dev/null || true)
[ -z "$input" ] && exit 0

root=$(git rev-parse --show-toplevel 2>/dev/null) || root="${CLAUDE_PROJECT_DIR:-.}"
script="$root/.claude/hooks/require_autonomy.py"
[ -f "$script" ] || exit 0

tmp=$(mktemp 2>/dev/null) || exit 0
printf '%s' "$input" > "$tmp"
# 実際に起動できる Python を選ぶ(require-outlook.sh と同じ:Windows の WindowsApps の空の代理を避ける)。
py=""
for c in py python3 python; do
  p=$(command -v "$c" 2>/dev/null) || continue
  if "$p" --version >/dev/null 2>&1; then py="$p"; break; fi
done
if [ -z "$py" ] && [ -x "${LOCALAPPDATA:-}/Programs/Python/Python312/python.exe" ]; then
  py="${LOCALAPPDATA}/Programs/Python/Python312/python.exe"
fi
[ -n "$py" ] || { rm -f "$tmp"; exit 0; }
"$py" "$script" "$root" "$tmp" 2>/dev/null
rm -f "$tmp"
exit 0
