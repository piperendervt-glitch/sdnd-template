# SDND Architecture

## SDNDとは

SDND（Spec-Driven Novel Development）は、LLM を活用した長編小説制作のためのフレームワークである。不変ルール（Invariants）・正史記録（Canon）・品質検査（QA）の3つの柱により、数十話〜数百話規模の物語でも整合性を維持しながら執筆を進めることができる。LLM の幻覚（ハルシネーション）を「別の LLM インスタンスによる検査」で検出・修正するセルフリペアアーキテクチャが最大の特徴。

---

## 設計原則

### 1. Invariant-first（不変則を最初に定義する）

物語世界で「絶対に破ってはならないルール」を執筆開始前に定義する。

```
invariants.md を定義 → 全エピソードが invariants に準拠 → QA が違反を検出
```

- ルールなき執筆は、テストなきコーディングと同じ
- INV は「物語のコンパイルエラー」を防ぐ型システムに相当する
- 追加は可能だが、既存 INV の削除・矛盾する変更は禁止

**なぜ最初に定義するか**: LLM は指示がなければ「それっぽい展開」を自由に生成する。INV があることで、Writer エージェントの出力空間が制約され、一貫性のある物語が生まれる。

### 2. Canon = Append-only Truth（正史は追記のみ）

確定した事実は変更しない。この不可逆性が物語の時間的一貫性を保証する。

- Canon エントリは一度 confirmed になったら改変不可
- 誤記の訂正は備考欄に記録（本文の改変ではない）
- レトコン（過去の事実の書き換え）は禁止

**データベースとの類推**: Canon は append-only のイベントログ。`UPDATE` や `DELETE` は存在せず、`INSERT` のみ。これにより「過去の事実と矛盾する」タイプの不整合が構造的に防止される。

### 3. Separation of Concerns（責務分離）

一つの LLM インスタンスに「書く・検査する・登録する」を同時にやらせない。

| エージェント | 入力 | 出力 | 書き込み権限 |
|-------------|------|------|------------|
| Writer | specs + canon + 指示 | EP本文 + canon-proposal | story/ のみ |
| QA | EP本文 + specs + canon | QAレポート | qa/reports/ のみ |
| Editor | canon-proposal + QAレポート | Canon エントリ + specs更新 | specs/ meta/ canon/ |

**なぜ分離するか**: 同一の LLM セッションに「書いたものを自分で検査しろ」と指示しても、自分の出力にバイアスがかかり、矛盾を見逃す。別インスタンスの QA は「白紙の目」で検査できる。

### 4. QA as Self-Repair（QA による自己修復）

LLM は確率的に幻覚を生成する。これを防ぐのではなく、**検出して修復する**設計。

```
Writer が幻覚を含むテキストを生成
  → QA が specs/canon と照合して矛盾を検出
    → Writer が QA 指摘に基づいて修正
      → QA が再検査して PASS
```

- 「幻覚を出さない Writer」を目指すのではなく、「幻覚を見つける QA」を充実させる
- QA の検出精度は specs の充実度に比例する（検査基準が曖昧なら検出できない）
- QA 自体も幻覚を出しうるため、PM（人間）が最終判断する

### 5. Specs Hierarchy（仕様の階層化）

LLM のコンテキストウィンドウは有限。全仕様を毎回読み込むとトークンが枯渇する。

| TIER | ロードタイミング | 内容 | トークン目安 |
|------|----------------|------|------------|
| TIER 1 | 常時 | invariants + characters_state + quick_ref | 6-11K |
| TIER 2 | エピソード実行時 | active canon + open_loops | +5-8K |
| TIER 3 | 必要な時だけ | world + system + characters_detail + archive | 必要分のみ |

**設計の勘所**: TIER 1 は「嘘をつかないための最小知識」。これだけ読めば重大な矛盾は防げる。TIER 2 は「直近の文脈」。TIER 3 は「辞書を引く」。

---

## ワークフロー

```mermaid
flowchart TD
    PM[PM: エピソード指示] --> Writer
    Writer[Writer Agent] -->|EP本文 + canon-proposal| QA
    QA[QA Agent] -->|QAレポート| Decision{PASS?}
    Decision -->|FAIL| Writer
    Decision -->|PASS| Editor
    Editor[Editor Agent] -->|Canon登録 + specs更新| Canon[(Canon)]
    Canon --> QuickRef[quick_ref.md 更新]
    Canon --> Loops[open_loops.md 更新]
    Canon --> CharState[characters_state.md 更新]
    QuickRef --> NextEP[次のエピソードへ]
    Loops --> NextEP
    CharState --> NextEP
    NextEP --> PM
```

### フロー詳細

1. **PM（人間）** がエピソードの方向性を指示
2. **Writer** が TIER 1-2 を読み込み、EP 本文と canon-proposal を生成
3. **QA** が EP 本文を全 INV・CANON・LOOP と照合し、レポートを生成
4. **PASS** なら Editor に進む。**FAIL** なら指摘箇所を Writer が修正
5. **Editor** が Canon エントリを作成し、関連する specs/meta を更新
6. 更新された specs/canon を次のエピソードの Writer が参照する

---

## ファイル間の依存関係

```mermaid
graph LR
    subgraph "TIER 1（常時ロード）"
        INV[invariants.md]
        CS[characters_state.md]
        QR[quick_ref.md]
    end

    subgraph "TIER 2（実行時ロード）"
        AC[canon/active/*.md]
        OL[open_loops.md]
    end

    subgraph "TIER 3（参照時ロード）"
        WD[world.md]
        SYS[system.md]
        CD[characters_detail.md]
        AR[canon/archive/*.md]
    end

    subgraph "出力"
        EP[story/ep-NNN.md]
        QA_R[qa/reports/ep-NNN-qa.md]
        CE[canon/active/canon-NNN.md]
    end

    INV --> EP
    CS --> EP
    QR --> EP
    AC --> EP
    OL --> EP

    EP --> QA_R
    INV --> QA_R
    CS --> QA_R
    AC --> QA_R

    QA_R --> CE
    CE -->|更新| QR
    CE -->|更新| CS
    CE -->|更新| OL
    CE -->|移動| AR

    SYS -.->|参照時| EP
    WD -.->|参照時| EP
    CD -.->|参照時| EP
```

### 同期ルール

以下のファイルは常に整合していなければならない:

| ソース | 同期先 | 同期タイミング |
|--------|--------|--------------|
| Canon エントリ | quick_ref.md | 毎エピソード確定後 |
| Canon エントリ | characters_state.md | キャラ状態変化時 |
| Canon エントリ | open_loops.md | ループ進展/解決時 |
| active/ overflow | archive/ | active が N 件超過時 |

---

## ディレクトリ構成

```
{project}/
├── CLAUDE.md                    # PM向けプロジェクト指示
├── sdnd-config.yaml             # プロジェクト設定
├── specs/
│   ├── _index.md                # TIER ロードガイド
│   ├── core/                    # TIER 1: 常時参照
│   │   ├── invariants.md        # 不変ルール
│   │   └── characters_state.md  # キャラ現在状態
│   └── reference/               # TIER 3: 必要時参照
│       ├── world.md             # 世界設定
│       ├── system.md            # コアシステム体系
│       └── characters_detail.md # キャラ詳細設定
├── canon/
│   ├── quick_ref.md             # TIER 1: 最新状態スナップショット
│   ├── active/                  # TIER 2: 直近N話
│   └── archive/                 # TIER 3: 過去の正史
├── story/                       # エピソード本文
├── qa/reports/                  # QA レポート
├── meta/                        # オープンループ・perf ログ
├── policies/                    # 運用ポリシー
├── templates/                   # テンプレート
├── tools/                       # 自動化スクリプト
├── docs/                        # 本ドキュメント群
└── .claude/agents/              # エージェント定義
```
