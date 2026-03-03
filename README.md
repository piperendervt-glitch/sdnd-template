# SDND Template

**仕様駆動で長編小説を矛盾なく生成するためのフレームワーク**

---

## SDND とは？

SDND（Spec-Driven Novel Development）は、LLM による長編小説の生成を「仕様ファイル群」で制御する手法です。
不変ルール（Invariants）・キャラクター状態・世界設定をコードのように管理し、
エピソードごとに QA（品質検査）を実行して矛盾を自動検出します。
Canon（確定事実）の append-only 管理により、物語が長くなっても整合性を維持できます。

---

## クイックスタート

1. **リポジトリ作成** — GitHub で「Use this template」をクリックして新しいリポジトリを作成
2. **設定ファイル編集** — `sdnd-config.yaml` のプロジェクト名・ジャンル・言語を設定
3. **仕様ファイル記入** — `examples/{ジャンル}/` を参考に `specs/` 配下のファイルを記入
   - `specs/core/invariants.md` — 物語世界の不変ルール
   - `specs/core/characters_state.md` — キャラクターの現在状態
   - `specs/reference/world.md` — 世界設定
   - `specs/reference/system.md` — コアシステム（魔法体系・技術制約など）
   - `specs/reference/characters_detail.md` — キャラクター詳細設定
4. **第1話執筆** — Claude Code で `.claude/agents/writer` を呼び出してエピソード本文を生成
5. **QA 実行** — `.claude/agents/qa` で品質検査を実行し、矛盾や不整合を検出
6. **Canon 登録** — QA PASS 後、`.claude/agents/editor` で確定事実を Canon に登録

> 詳しい手順は `docs/ARCHITECTURE.md` を参照してください。

---

## ディレクトリ構成

```
sdnd-template/
├── .claude/agents/          # LLM エージェント定義（Writer / QA / Editor）
├── specs/
│   ├── core/                # TIER 1: 常時読み込み（不変ルール・キャラ状態）
│   └── reference/           # TIER 3: 参照時のみ（世界設定・システム・キャラ詳細）
├── canon/
│   ├── quick_ref.md         # Canon スナップショット（TIER 1）
│   ├── active/              # 直近 N 話の Canon エントリ（TIER 2）
│   └── archive/             # 過去の Canon エントリ（TIER 3）
├── story/                   # エピソード本文
│   └── arc1/                # アーク単位でサブディレクトリ分割
├── qa/
│   ├── checklist.md         # QA チェック項目
│   └── reports/             # QA レポート出力先
├── meta/
│   ├── open_loops.md        # オープンループ（未解決伏線）管理
│   ├── perf_log.csv         # パフォーマンスログ
│   └── phase_plan.md        # フェーズ計画
├── templates/               # Canon エントリ・QA レポート・エピソードのテンプレート
├── policies/                # Canon 承認ゲート・Git 運用ルール
├── tools/                   # 自動化スクリプト
├── docs/                    # 設計ドキュメント
├── examples/                # ジャンル別記入例（fantasy / mystery / sci-fi）
├── CLAUDE.md                # Claude Code プロジェクト設定
└── sdnd-config.yaml         # プロジェクト設定ファイル
```

---

## ドキュメント

| ファイル | 内容 |
|---------|------|
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | SDND の設計思想と 5 つの設計原則 |
| [docs/SCALING_GUIDE.md](docs/SCALING_GUIDE.md) | 100話・200話超のスケーリング対策 |
| [docs/QA_PATTERNS.md](docs/QA_PATTERNS.md) | 矛盾検出パターン（14 種・実績ベース） |
| [docs/GENRE_ADAPTATION.md](docs/GENRE_ADAPTATION.md) | ジャンル別カスタマイズガイド |

---

## ジャンル別記入例

`examples/` ディレクトリに 3 ジャンルの記入例を収録しています。

| ジャンル | ディレクトリ | 概要 |
|---------|------------|------|
| ファンタジー | `examples/fantasy/` | 異世界転生・魔法体系（sdnd-eldia ベース） |
| ミステリー | `examples/mystery/` | 現代日本・本格推理（フェアプレイ原則） |
| SF | `examples/sci-fi/` | 宇宙 SF・銀河連邦（ハード SF 寄り） |

---

## 元プロジェクト

本テンプレートは [sdnd-eldia](https://github.com/pipe-render/sdnd-eldia) から抽出・汎用化されたものです。
sdnd-eldia は異世界転生ファンタジー全 35 話（3 アーク）を SDND 手法で完結させたプロジェクトで、
そこで得られた知見（QA パターン、スケーリング課題、Canon 運用ノウハウ）がこのテンプレートに反映されています。

---

## ライセンス

[MIT](LICENSE)
