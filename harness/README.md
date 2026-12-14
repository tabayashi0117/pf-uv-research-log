# ハーネス —— 研究で AI を動かす仕組みの実物

[`book/ja/04_AIとの協業.md`](../book/ja/04_AIとの協業.md) は「どういう体制に落ち着いたか」を書いた。この `harness/` は、その体制を実際に動かしている手順・設定・プロンプトを、2026-12-14 時点の実物で示す。研究で AI を動かす仕組みについて問い合わせをいただいたので、答えをここにまとめた。

| ファイル | 中身 |
|---|---|
| [01_動かし方.md](01_動かし方.md) | 置き場所、セッションの起動、親と子、発注文、台帳、巡回、計算機、フック |
| [02_書く役と壊す役.md](02_書く役と壊す役.md) | 証明を書く役と壊す役への指示の書き分け、やり取りの回し方、AI に任せる所と人が決める所 |
| [03_論文とLean.md](03_論文とLean.md) | 研究ノートから論文、投稿、論理の再検証、Lean 4 による完全な形式化、改訂版までの流れ |
| [04_見つかった誤り.md](04_見つかった誤り.md) | この構成で実際に見つかった誤り(AI の誤り、論文の誤り、監査する側の誤り) |
| [examples/](examples/README.md) | 設定ファイル・フック・エージェントの型・発注文(プロンプト)・形式化の依頼書の実物 |

よく聞かれる 3 つの問いへの答えの場所:

- 証明役と反駁役への指示の書き分け方と、やり取りの回し方 → [02](02_書く役と壊す役.md) §1〜§3、実物は [examples/orders/](examples/orders/)
- どこまで AI に任せ、どこを人が判断しているか → [02](02_書く役と壊す役.md) §4
- 実際に見つかった誤りの例 → [04](04_見つかった誤り.md)

## 前提

- 使っているのは [Claude Code](https://claude.com/claude-code)(CLI とデスクトップアプリ)。サブエージェント・フック・スキル・定期実行はどれも Claude Code の標準の機能で、自作したのは規則の文書とフックのスクリプトだけである。形式化の一部には Google Antigravity を使った([03](03_論文とLean.md) §4)。
- 研究の記録は、私的な Git リポジトリ(以下 assistant)に置いている。研究以外の私事も入っているので、リポジトリそのものは公開しない。ここに写したのは研究の運用の部分だけで、パス・計算機名・未公開の研究の内容は除くか置き換えた。
- 仕組みは研究の途中で何度も作り直した。規則の数は多く、過剰な所もある(12 月に自分で点検した結果を [01](01_動かし方.md) §8 に書いた)。真似をするなら、事故から入った規則と、その理由のほうを見てほしい。

## English summary

This folder documents, as of 2026-12-14, the harness used to run Claude Code for this research: how sessions are launched, how a coordinating session dispatches written work orders to sub-agents, how prover and refuter roles are separated and cycled, what is left to the human, how the papers went from research notes to arXiv and to a complete Lean 4 formalization, and concrete errors the setup caught. The documents are in Japanese; [examples/](examples/README.md) contains the actual configuration files, hooks, agent definitions and prompts (with local paths replaced).
