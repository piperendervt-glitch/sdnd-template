# SDND Scaling Guide

長編化に伴うスケーリング課題と対策をまとめる。

---

## 課題1: コンテキストウィンドウ飽和

### 問題

LLM のコンテキストウィンドウは有限（Claude の場合 200K トークン）。エピソード数が増えるにつれ、以下のデータが線形に増大する:

| データ | 増加率（1EP あたり） | 30EP時 | 100EP時 |
|--------|-------------------|--------|---------|
| Canon エントリ | ~2-4K 文字/EP | ~90K 文字 | ~300K 文字 |
| characters_state.md | ~0.5-1K 文字/EP（Status 列の肥大化） | ~25K 文字 | ~80K 文字 |
| open_loops.md | ~0.3K 文字/LOOP | ~5K 文字 | ~15K 文字 |
| specs 本体 | ほぼ固定（QA 指摘での補記で微増） | ~10K 文字 | ~15K 文字 |

全データを毎回ロードすると、EP-40〜60 あたりでコンテキストウィンドウの実効的な限界に達する。

### 実測データ（sdnd-eldia プロジェクト）

| 指標 | EP-001 | EP-015 | EP-023 | EP-035 |
|------|--------|--------|--------|--------|
| Canon 総文字数 | 2K | 45K | 82K | 145K |
| specs 総文字数 | 8K | 12K | 14K | 15K |
| characters_state.md | 0.5K | 3K | 5K | 8K |
| quick_ref.md | 0.3K | 1.5K | 2K | 3K |
| TIER 1 合計 | ~9K | ~17K | ~21K | ~26K |

### 対策: Canon 3層分離 + Specs 階層化

```
Canon 3層分離:
  quick_ref.md  (TIER 1)  — 常時ロード。~3K 文字上限
  active/       (TIER 2)  — 直近5話のみ。~15-20K 文字
  archive/      (TIER 3)  — 必要時のみ参照

Specs 階層化:
  core/         (TIER 1)  — invariants + characters_state。~10-15K
  reference/    (TIER 3)  — world + system + characters_detail。必要時のみ
```

**効果**: TIER 1+2 のロード量を常時 ~30-40K 文字に抑制。EP 数に対して定数。

### 追加対策: characters_state.md の圧縮

characters_state.md の Status 列は EP が進むにつれて肥大化する（sdnd-eldia では EP-035 時点で PC-001 の Status 列だけで ~2K 文字）。

対策:
1. Status 列は「最新の状態」のみ記載し、履歴は備考コメントに移す
2. 備考コメントは定期的に整理（解決済みの情報を削除）
3. 詳細な履歴は Canon エントリ側に委ねる

---

## 課題2: QA 相互参照の爆発

### 問題

QA は「全 INV × 全 Canon × 全 LOOP」の整合性をチェックする必要がある。

- INV: 10-20 ルール（ほぼ固定）
- Canon: N 件（EP 数に比例）
- LOOP: M 件（累計。resolved 含む）

チェック量は O(N × M) で増大する。EP-30 を超えるとQA の見落としが増え始める。

### 実測データ

| EP 範囲 | QA 所要時間（概算） | 見落とし率 |
|---------|-------------------|-----------|
| EP-001〜010 | 短い | ほぼゼロ |
| EP-011〜020 | 中程度 | 低い |
| EP-021〜030 | 長い | LOOP 同期漏れが増加 |
| EP-031〜035 | 長い | Canon 記録の不正確さが増加 |

### 対策: QA 3パス分割

QA を単一パスではなく3パスに分割する:

```
Pass 1: INV チェック（invariants.md のみ参照）
  → ルール違反を機械的にチェック。最も重要。

Pass 2: 連続性チェック（直近 3-5 話の Canon + characters_state のみ参照）
  → 前話との矛盾を検出。

Pass 3: 伏線チェック（open_loops.md のみ参照）
  → LOOP の進展・放置を確認。
```

**効果**: 各パスの参照範囲が限定されるため、見落としが減少。

---

## 課題3: 伏線管理の複雑化

### 問題

LOOP（オープンループ = 未回収の伏線）は配置するたびに増え、回収するまで管理し続ける必要がある。sdnd-eldia では最大10本の LOOP を同時管理した。

LOOP が多すぎると:
- Writer が LOOP の存在を忘れて矛盾する描写を書く
- QA が LOOP の進展をチェックしきれない
- 読者が伏線を追えなくなる

### 対策: 優先度フィルタ + active/dormant 分類

```
open_loops.md の構造:

## Active Loops（現在進行中・Writer は毎話意識すべき）
| Loop ID | Priority | Summary | Since | Last Touched |
|---------|----------|---------|-------|-------------|
| LOOP-003 | HIGH | ... | EP-004 | EP-029 |

## Dormant Loops（配置済みだが当面触らない）
| Loop ID | Priority | Summary | Since | Last Touched |
|---------|----------|---------|-------|-------------|
| LOOP-006 | LOW | ... | EP-008 | EP-017 |
```

- **Active**: 直近のアーク/フェーズで進展させるべき LOOP
- **Dormant**: 配置済みだが、意図的に寝かせている LOOP
- Writer は TIER 2 ロード時に Active のみ参照すればよい
- 同時管理の Active LOOP は **5本以下** が推奨上限

---

## 臨界点の目安

| 対策レベル | 想定限界 | 実装内容 |
|-----------|---------|---------|
| 対策なし | EP 40-68 | 全データを毎回ロード。コンテキスト飽和で破綻 |
| **Phase A** | EP ~100 | Canon 3層分離 + Specs 階層化（本テンプレートのデフォルト構成） |
| **Phase B** | EP ~200 | QA 3パス分割 + 自動チェッカー（tools/ にスクリプト追加） |
| **Phase C** | EP 数に依存しない | RAG（検索拡張生成）導入。Canon/specs を埋め込みベクトルで検索 |

### Phase A（本テンプレートのデフォルト）

- Canon 3層分離（quick_ref + active + archive）
- Specs 階層化（TIER 1 / TIER 2 / TIER 3）
- characters_state.md の定期圧縮
- open_loops.md の active/dormant 分類

### Phase B（EP 100 超で推奨）

- QA の 3パス分割実行
- INV チェックの自動化スクリプト（※ 要自作。例: `tools/check_invariants.sh`）
  - リソース計算の数値整合性を自動検証
  - キャラ位置の連続性チェック
- Canon エントリのフォーマット自動検証

### Phase C（EP 200 超で推奨）

- Canon/specs の埋め込みベクトル化
- エピソード執筆時に関連する Canon を RAG で検索
- QA チェック時に過去の類似指摘を検索して参照
- コンテキストウィンドウの使用量が EP 数に依存しなくなる

---

## スケーリング設計のチェックリスト

新しい SDND プロジェクトを始める際に確認すべき項目:

- [ ] 予定話数に応じた対策レベルを選定したか
- [ ] `sdnd-config.yaml` の `canon.active_window` を適切に設定したか
- [ ] invariants.md のルール数は 20 以下か
- [ ] characters_state.md の Status 列に圧縮ルールを設けたか
- [ ] open_loops.md に active/dormant の分類を導入したか
- [ ] TIER 1 の合計トークン数が 15K 以下に収まるか
