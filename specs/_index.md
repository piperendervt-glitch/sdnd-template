# Specs Loading Guide

本ファイルはスペックの読み込み階層を定義する。
エピソード執筆・QA 実行時、各 TIER に応じてファイルをロードすること。

<!-- ガイド:
  TIER 分離はLLMのコンテキストウィンドウを効率的に使うための設計。
  TIER 1 は全タスクで必須ロード、TIER 2 はエピソード実行時、
  TIER 3 は必要な時だけロードする。トークン予算に応じて調整すること。
-->

---

## TIER 1: 必須読み込み（全エピソード・全QAで常にロード）

| ファイル | 説明 |
|---------|------|
| `specs/core/invariants.md` | 不変ルール（INV-*） |
| `specs/core/characters_state.md` | キャラクター現在状態 |
| `canon/quick_ref.md` | Canon 最新状態スナップショット |

**トークン目安**: ~{TIER1トークン数}K tokens

<!-- ガイド:
  TIER 1 のトークン目安は作品規模に応じて設定する。
  目安: invariants 2-3K + characters_state 2-5K + quick_ref 2-3K = 6-11K
  15K を超える場合はファイル分割を検討すること。
-->

---

## TIER 2: エピソード実行時に追加ロード

| ファイル | 説明 |
|---------|------|
| `canon/active/*.md` | 直近5話の CANON エントリ |
| `meta/open_loops.md` | オープンループ一覧 |

**トークン目安**: TIER 1 + TIER 2 で ~{TIER1+2トークン数}K tokens

<!-- ガイド:
  active ウィンドウのサイズ（直近N話）は作品のペースに応じて調整する。
  短編連作なら3話、長編なら5-7話が目安。
-->

---

## TIER 3: 参照時のみ（該当箇所を扱う場合にのみロード）

| ファイル | ロード条件 |
|---------|----------|
| `specs/reference/world.md` | 地理・政治・社会が関係する場合 |
| `specs/reference/system.md` | {コアシステム}の戦闘・新ルール導入時 |
| `specs/reference/characters_detail.md` | キャラ深堀り・新キャラ登場時 |
| `canon/archive/*.md` | 過去エピソード参照時 |

<!-- ガイド:
  system.md のファイル名はジャンルに応じて変更可能。
  - ファンタジー: magic_physics.md（魔法体系・物理法則）
  - ミステリー: investigation_rules.md（捜査・推理のルール）
  - SF: tech_constraints.md（技術制約・物理法則）
  - ホラー: supernatural_rules.md（超自然現象のルール）
-->

---

## ロードルール

1. **TIER 1 は省略不可**。どのタスクでも必ず最初にロードする。
2. TIER 2 はエピソード執筆・QA 実行時に追加ロードする。
3. TIER 3 は必要な場合のみ、該当ファイルだけをロードする。
4. 不明な場合は TIER 1 のみでスタートし、不足を感じたら段階的に追加する。
