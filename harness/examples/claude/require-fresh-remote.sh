#!/usr/bin/env bash
# PreToolUse hook (Edit|Write|NotebookEdit):
# 古い作業コピーからの編集を防ぐ。ローカルが upstream より遅れていて、かつ
# **編集対象のファイルがリモート側でも変更されている**場合だけ編集を拒否し、
# 先に `git pull --rebase --autostash` を実行させる。
# 無関係なパスの遅れは警告(systemMessage)のみで通す(2026-09-04 改修:
# 以前は遅れがあれば全パスを拒否しており、7 G 並列運用で編集が頻繁に止まっていた)。
#
# 許可（exit 0）する場合:
#   - git リポジトリでない / upstream 未設定 / リモートに到達できない
#   - rebase・merge・cherry-pick・bisect の途中（衝突解決の編集を止めないため）
#   - 環境変数 CLAUDE_SKIP_FRESH_CHECK=1（脱出口）
#   - 遅れはあるが、編集対象パスがリモート側の差分に含まれない（警告のみ）
#   - 編集対象パスが stdin から取れない新規ファイル等（警告のみ）
#
# 脱出口が要る理由: 何らかの理由で `git pull` 自体が失敗する環境
# （例: Windows で使えない文字を含むパスがリモートに存在すると checkout が失敗する）では、
# このフックが「pull できない → 編集できない」のデッドロックを作る。
# その場合は CLAUDE_SKIP_FRESH_CHECK=1 を設定して回避し、原因（不正パス名など）を先に直すこと。
# 直近 FETCH_THROTTLE_SEC 秒以内に fetch 済みならネットワークアクセスを省略する。
set -uo pipefail
export PYTHONIOENCODING=utf-8   # Windows(cp932 コンソール)で日本語メッセージが化けるのを防ぐ
export PYTHONUTF8=1

FETCH_THROTTLE_SEC=300

input=$(cat 2>/dev/null || true)   # stdin(JSON): tool_input.file_path を使う

[ "${CLAUDE_SKIP_FRESH_CHECK:-}" = "1" ] && exit 0

root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$root" || exit 0
gitdir=$(git rev-parse --git-dir 2>/dev/null) || exit 0

# 衝突解決中は素通し
for f in rebase-merge rebase-apply MERGE_HEAD CHERRY_PICK_HEAD BISECT_LOG; do
  [ -e "$gitdir/$f" ] && exit 0
done

upstream=$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null) || exit 0
[ -n "$upstream" ] || exit 0
remote=${upstream%%/*}

mtime_of() {
  # GNU(coreutils / Git for Windows) は -c %Y、BSD/macOS は -f %m。数値でなければ空を返す。
  local m
  m=$(stat -c %Y "$1" 2>/dev/null) || m=$(stat -f %m "$1" 2>/dev/null) || m=""
  case "$m" in ''|*[!0-9]*) m="" ;; esac
  printf '%s' "$m"
}
now=$(date +%s)
last=$(mtime_of "$gitdir/FETCH_HEAD")
if [ -z "${last:-}" ] || [ $((now - last)) -ge "$FETCH_THROTTLE_SEC" ]; then
  # 2026-11-18: 大きなリポジトリで複数セッションの fetch が重なるとフック全体が時間切れになるので 8 秒で打ち切る
  # 2026-11-24: macOS には timeout が無い(command not found で毎回「fetch 失敗」扱いだった)。timeout → gtimeout → perl の alarm の順。
  if command -v timeout >/dev/null 2>&1; then tmo=(timeout 8)
  elif command -v gtimeout >/dev/null 2>&1; then tmo=(gtimeout 8)
  else tmo=(perl -e 'alarm shift; exec @ARGV' 8); fi
  if ! "${tmo[@]}" git fetch --quiet "$remote" >/dev/null 2>&1; then
    printf '%s\n' '{"systemMessage":"git fetch が失敗か 8 秒で時間切れ（オフライン・他セッションの fetch と競合？）。前回の fetch の結果で差分を確認します。"}'
    exit 0
  fi
fi

behind=$(git rev-list --count "HEAD..@{u}" 2>/dev/null) || exit 0
[ "${behind:-0}" -eq 0 ] && exit 0

# 2026-11-18: python3 は Git Bash では pyenv-win のシム(遅い)に解決されるので、py を先に試す
PYBIN=""
for c in py python3 python; do
  p=$(command -v "$c" 2>/dev/null) || continue
  if "$p" --version >/dev/null 2>&1; then PYBIN="$p"; break; fi
done
[ -n "$PYBIN" ] || exit 0
json_str() { printf '%s' "$1" | "$PYBIN" -c 'import json,sys; print(json.dumps(sys.stdin.read()))'; }

# 編集対象パス(リポジトリ相対)を stdin JSON から取る
# 注: Windows の pyenv シム経由では複数行の `python3 -c` が壊れるため、必ず1行で書く。
target=$(printf '%s' "$input" | "$PYBIN" -c 'import json,sys,os; d=json.load(sys.stdin); ti=d.get("tool_input") or {}; p=ti.get("file_path") or ti.get("notebook_path") or ""; r=sys.argv[1]; p=os.path.relpath(os.path.abspath(p), os.path.abspath(r)) if p else ""; sys.stdout.write(p.replace("\\","/"))' "$root" 2>/dev/null || true)

remote_changed=$(git diff --name-only "HEAD..@{u}" 2>/dev/null)

if [ -n "$target" ] && printf '%s\n' "$remote_changed" | grep -Fxq -- "$target"; then
  reason="ローカルの $(git rev-parse --abbrev-ref HEAD) が ${upstream} より ${behind} コミット遅れており、編集対象 ${target} はリモート側でも変更されています。古い作業コピーからの編集は他セッションの変更を巻き戻すため、先に 'git fetch origin master && git rebase --autostash origin/master' を実行してから編集し直してください。"
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":%s}}\n' "$(json_str "$reason")"
  exit 0
fi

msg="ローカルが ${upstream} より ${behind} コミット遅れています（編集対象 ${target:-<不明>} はリモート側で未変更なので続行）。区切りで 'git fetch origin master && git rebase --autostash origin/master' を実行してください。"
printf '{"systemMessage":%s}\n' "$(json_str "$msg")"
exit 0
