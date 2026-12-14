#!/usr/bin/env bash
# PreToolUse hook (Agent):
# 04_研究/ 配下の研究で、雑な計算による「成算」を用意せずに厳密な作業を発注するのを防ぐ
# （2026-09-13 ユーザー指示。ルート CLAUDE.md「04_研究/ での研究タスク」8.）。
# 本体は require_outlook.py（ヒアドキュメント禁止の規則に合わせて別ファイル）。
#
# 検査対象: Agent ツールの prompt に `_orders/<名前>.md` への参照が含まれ、そのファイルが
# `04_研究/` 配下に実在するとき。発注文に「## 成算」節も行頭の「成算不要:」も無ければ拒否（deny）。
# 許可する場合: 参照が無い／参照先が 04_研究/ の外／ファイルが無い／CLAUDE_SKIP_OUTLOOK_CHECK=1（脱出口）。
set -uo pipefail
export PYTHONIOENCODING=utf-8
export PYTHONUTF8=1

[ "${CLAUDE_SKIP_OUTLOOK_CHECK:-}" = "1" ] && exit 0

input=$(cat 2>/dev/null || true)
[ -z "$input" ] && exit 0

root=$(git rev-parse --show-toplevel 2>/dev/null) || root="${CLAUDE_PROJECT_DIR:-.}"
script="$root/.claude/hooks/require_outlook.py"
[ -f "$script" ] || exit 0

tmp=$(mktemp 2>/dev/null) || exit 0
printf '%s' "$input" > "$tmp"
# 2026-09-27: macOS には python が無く python3 だけのため、フックが無検査で素通りしていた。python3 を優先し、無ければ python。
# 2026-10-12: Windows では python3 が Microsoft Store の空の代理(WindowsApps)に解決され、実行に失敗してフックが素通りしていた。
# 実際に起動できる Python を選ぶ(--version が成功するもの)。
py=""
for c in py python3 python; do
  p=$(command -v "$c" 2>/dev/null) || continue
  if "$p" --version >/dev/null 2>&1; then py="$p"; break; fi
done
[ -n "$py" ] || { rm -f "$tmp"; exit 0; }
"$py" "$script" "$root" "$tmp" 2>/dev/null
rm -f "$tmp"
exit 0
