#!/usr/bin/env bash
# SessionStart hook: セッション開始時にローカルを最新のリモートへ同期する(2026-09-20 新設、ユーザー指示)。
#
# 背景: それまで SessionStart は `git fetch` だけで、pull はプロンプト(AGENT_PROMPTS・CLAUDE.md)の
# 指示に頼っていた。編集時の require-fresh-remote.sh は「編集対象がリモートでも変わっているとき」しか
# 止めないので、古い BOOT/STATUS を読んで作業を始める事故は防げなかった。
#
# 動作:
#   1. fetch する(失敗しても止めない)。
#   2. upstream より遅れていなければ「最新」と出して終わり。
#   3. 遅れていて、tracked ファイルに実差分が無ければ(CRLF だけの偽差分は無視)`git rebase --autostash <upstream>`
#      (fetch 済みの upstream へ直接 rebase する。2026-10-19 改訂:`git pull` は別セッションの fetch と重なると
#      FETCH_HEAD の複数行で "Cannot rebase onto multiple branches" になるため)。
#      衝突したら `git rebase --abort` で元に戻し、警告を出す。
#   4. tracked ファイルに実差分がある(= 自分か別セッションの未コミット作業がある)ときは **pull しない**。
#      同じ作業コピーで別セッション・ワーカーが編集中かもしれず、autostash が相手の作業を巻き込むため。
#      代わりに「先に commit してから pull せよ」という警告をコンテキストに出す。
# 出力(stdout)はセッションのコンテキストに入るので、エージェントは同期の成否を必ず目にする。
# 脱出口: CLAUDE_SKIP_SESSION_SYNC=1。
set -uo pipefail
export PYTHONIOENCODING=utf-8
export PYTHONUTF8=1

[ "${CLAUDE_SKIP_SESSION_SYNC:-}" = "1" ] && exit 0

root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$root" || exit 0
# NUM 採番の検出フック(.githooks)を有効にする(2026-10-26、相談回答_NUM採番の衝突の根絶、無出力)
if [ -d .githooks ] && [ "$(git config --get core.hooksPath 2>/dev/null)" != ".githooks" ]; then
  git config core.hooksPath .githooks >/dev/null 2>&1 || true
fi
gitdir=$(git rev-parse --git-dir 2>/dev/null) || exit 0

for f in rebase-merge rebase-apply MERGE_HEAD CHERRY_PICK_HEAD BISECT_LOG; do
  if [ -e "$gitdir/$f" ]; then
    echo "[session-start-sync] rebase/merge の途中なので同期を見送った。先に解決してから 'git pull --rebase' を実行すること。"
    exit 0
  fi
done

branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "?")
upstream=$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null) || {
  echo "[session-start-sync] ブランチ '$branch' に upstream が無いので自動同期しない。研究タスクの前に 'git fetch origin && git rebase origin/master'(または master の取り込み)を手動で行うこと。"
  exit 0
}

if ! git fetch --quiet >/dev/null 2>&1; then
  echo "[session-start-sync] git fetch に失敗(ネットワーク不通か認証)。ローカルは最新でない可能性がある。編集前に 'git pull --rebase' を試すこと。"
  exit 0
fi

behind=$(git rev-list --count "HEAD..$upstream" 2>/dev/null || echo 0)
ahead=$(git rev-list --count "$upstream..HEAD" 2>/dev/null || echo 0)
if [ "$behind" = "0" ]; then
  echo "[session-start-sync] ローカル($branch)は $upstream に対して最新(未 push のコミット: $ahead)。"
  exit 0
fi

# tracked の実差分(CRLF だけの偽差分は無視)
if git diff --quiet --ignore-cr-at-eol 2>/dev/null && git diff --cached --quiet --ignore-cr-at-eol 2>/dev/null; then
  if out=$(git rebase --autostash "$upstream" 2>&1); then
    echo "[session-start-sync] $upstream から $behind コミットを取り込んだ(git rebase --autostash $upstream、未 push: $ahead)。BOOT/STATUS/INBOX は取り込み後の版を読むこと。"
  else
    git rebase --abort >/dev/null 2>&1 || true
    echo "[session-start-sync] 警告: 自動 pull が失敗したので元に戻した($behind コミット遅れのまま)。原因を確認し、手動で 'git fetch origin master && git rebase --autostash origin/master' を通してから作業を始めること。"
    echo "$out" | tail -3
  fi
else
  echo "[session-start-sync] 警告: $upstream より $behind コミット遅れているが、tracked ファイルに未コミットの変更があるため自動 pull を見送った(別セッション・ワーカーの作業を巻き込まないため)。"
  echo "  自分の変更なら対象パスだけ commit してから 'git pull --rebase' を実行し、その後で BOOT/STATUS/INBOX を読むこと。別セッションの変更なら触らず、'git ls-tree -r origin/master -- <path>' と 'git show origin/master:<path>' でリモートの版を読むこと。"
  git status --short --untracked-files=no | head -5
fi
exit 0
