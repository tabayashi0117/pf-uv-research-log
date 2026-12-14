# 実物の写し

assistant の中の実際のファイルを、2026-12-14 時点でそのまま写した。変えたのはローカルの絶対パス(`<assistant>`・`<repos>`・`<home>` に置換)と、未公開の事柄に触れる数か所の文だけである。文中の「ユーザー」は私のこと。文中で参照している他のファイル(`04_研究/CLAUDE.md`、`LANE_RULES.md`、`TRAPS.md` など)は公開していない。`G4` などは並行する別のテーマの記号で、`E05-P62`・`F-A2-?`・`T93` などは台帳・罠の表の項目の番号である(台帳の写しは [`data/ledgers/`](../../data/ledgers/README.md))。

## Claude Code の設定とフック(`claude/`)

| ファイル | 中身 |
|---|---|
| [settings.json](claude/settings.json) | フックの登録と権限。force push の禁止 |
| [session-start-sync.sh](claude/session-start-sync.sh) | 起動時にリモートの最新を取り込む。未コミットの変更があれば見送って警告 |
| [require-fresh-remote.sh](claude/require-fresh-remote.sh) | 編集の前に、編集対象がリモートでも変わっていれば拒否 |
| [require-outlook.sh](claude/require-outlook.sh) | サブエージェントの起動の前に、発注文の「成算」の節を検査する(本体の Python は別テーマ固有の検査が多いので写していない) |
| [require-ready-empty.sh](claude/require-ready-empty.sh) | 止まる前に、出せる発注が残っていないかを検査する(本体の Python は同上) |

## サブエージェントの型(`agents/`)

| ファイル | 中身 |
|---|---|
| [opus-high.md](agents/opus-high.md) | 監査だけの型。「作法」の節が全ての型の共通の作法の正本 |
| [opus-medium.md](agents/opus-medium.md) | 証明の書き下しなど、監査以外の標準の型 |
| [sonnet-applier.md](agents/sonnet-applier.md) | 処方の逐語の適用、台帳の連結などの機械的な作業 |
| [fable-hard.md](agents/fable-hard.md) | 私が名指しで許したときだけ使う型。出力の上限の事故の防止つき |

## スキル(`skills/`)

| ファイル | 中身 |
|---|---|
| [math-research.md](skills/math-research.md) | 数学の研究の手順:台帳の構成、作業のループ、成算と kill-check、禁止事項、検証の手続き、報告の基準、読み込みの節約 |

## 発注文 —— サブエージェントへの実際のプロンプト(`orders/`)

| ファイル | 役 | 時期 |
|---|---|---|
| [0_共通規則.md](orders/0_共通規則.md) | この研究の全ての子に共通の規則(必ず守ること、成果の冒頭の欄、報告の形、処方の書式、閉鎖の主張、成算) | 2026-09 |
| [1_対抗仮説_A3-w01b.md](orders/1_対抗仮説_A3-w01b.md) | 壊す役(書き手の形):主張を壊す機構を作りに行く。判定文を起動の前に固定 | 2026-09-23 |
| [2_閉鎖を壊す監査_A2-aud02.md](orders/2_閉鎖を壊す監査_A2-aud02.md) | 壊す役(監査):「この方式では届かない」という閉鎖の判定を壊しに行く | 2026-09-24 |
| [3_論文の盲検_V38共通.md](orders/3_論文の盲検_V38共通.md) | 壊す役(査読):原稿だけを渡す盲検の査読の共通の発注文 | 2026-11-17 |
| [4_修正候補の監査_V38.md](orders/4_修正候補の監査_V38.md) | 壊す役の監査:指摘と修正案が正しいかを別の体が判定し、処方を書く | 2026-11-18 |

書く役(証明の書き下し)の発注文は、研究の期間の後のものは未公開の研究の内容を含むので写していない。書く役への指示の要点は [02](../02_書く役と壊す役.md) §1、作法は [agents/opus-high.md](agents/opus-high.md) の「作法」の節にある。

## 形式化の依頼書

| ファイル | 中身 |
|---|---|
| [lean_swarm_依頼書_抜粋.md](lean_swarm_依頼書_抜粋.md) | Lean 4 による完全な形式化を Antigravity の swarm に頼んだ依頼書の抜粋(完了の基準、禁止事項、穴の台帳、停止の条件) |
