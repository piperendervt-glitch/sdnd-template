# Canon 承認ゲート・ルール

## Canon とは
Canon（正史）はこの物語世界で「実際に起きたこと」として確定された事実の記録である。
一度 Canon に記録された事象は、原則として変更・撤回できない。

---

## Canon エントリの構造

各 Canon エントリは `canon/active/canon-{NNN}.md` として保存される。
テンプレートは `canon/active/CANON-TEMPLATE.md` を使用する。

---

## Canon 承認ゲート

Canon エントリを確定する前に、以下のゲートをすべて通過すること。

### Gate 1: エピソード完成
- エピソード本文が `story/arc{N}/ep-{NNN}.md` に保存されている

### Gate 2: QA レポート完了
- QA レポートが `qa/reports/ep-{NNN}-qa.md` に保存されている
- 判定が **PASS**（Blocker 0件 / Major 0件）であること
- 不変ルール（INV-*）違反がないことを確認済み

### Gate 3: Open Loops 同期
- `meta/open_loops.md` の該当ループが適切に更新されている
  - 新規ループの追加
  - 既存ループの進展記録
  - 解決ループの status 変更

### Gate 4: Quick Reference 更新
- `canon/quick_ref.md` が最新状態に更新されている
- キャラクター状態、アクティブループ、重要イベントが反映されている
- `specs/core/characters_state.md` と同期していること

---

## ローリングウィンドウ管理

### Active ウィンドウ
- サイズ: **直近 N 話分**（`sdnd-config.yaml` の `canon.active_window` で設定。デフォルト: 5）
- 保存先: `canon/active/`

### Archive への移動
- active 内が **N+1 ファイル以上** になったら、最古のエントリを `canon/archive/` に移動
- 移動手順:
  1. `mv canon/active/canon-{oldest}.md canon/archive/`
  2. active 内が N ファイル以下になるまで繰り返す
  3. 移動の記録を新しい Canon エントリの REV ログに記載する

### Archive の参照
- 通常のエピソード執筆では archive を読まない（TIER 3）
- 過去のイベントを参照する必要がある場合のみロードする

---

## Canon の修正（例外的措置）
- 原則として Canon は不変
- 明らかな記載ミス（タイポ・数値誤り）のみ修正可
- 修正時は備考欄に修正理由と修正日を記録する
- ストーリー上の事実の撤回（レトコン）は禁止（INV-B02 参照）
