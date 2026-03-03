#!/bin/bash
# log_perf.sh — perf_log.csv にパフォーマンスデータを自動記録する
#
# 使い方:
#   ./tools/log_perf.sh <task_id> <phase> <ep_number> <start_timestamp> [note]
#
# 引数:
#   task_id          作業の識別子（例: write-ep-001, qa-ep-001）
#   phase            作業フェーズ: draft | qa | canon | revision
#   ep_number        エピソード番号（整数）
#   start_timestamp  作業開始時の UNIX タイムスタンプ（date +%s で取得）
#   note             （任意）メモ
#
# 例:
#   START=$(date +%s)
#   # ... 作業 ...
#   ./tools/log_perf.sh write-ep-001 draft 1 $START "初稿完了"
#
# 設定:
#   sdnd-config.yaml の以下のキーを参照:
#     paths.story           エピソード本文のルートディレクトリ
#     paths.specs_core      specs/core のパス
#     paths.specs_reference specs/reference のパス
#     paths.canon_active    canon/active のパス
#     paths.canon_archive   canon/archive のパス
#     paths.canon_quick_ref canon/quick_ref.md のパス
#     paths.qa_reports      QAレポートのディレクトリ
#     paths.open_loops      open_loops.md のパス
#     paths.perf_log        perf_log.csv のパス
#     episode.arc           現在のアーク番号
#
# 依存: _common.sh（同ディレクトリ）

set -euo pipefail

# --- 共通関数読み込み ---
source "$(dirname "$0")/_common.sh"
cd "$PROJECT_ROOT"

# --- 引数チェック ---
if [ $# -lt 4 ]; then
  echo "Usage: $0 <task_id> <phase> <ep_number> <start_timestamp> [note]"
  echo "  phase: draft | qa | canon | revision"
  exit 1
fi

TASK_ID="$1"
PHASE="$2"
EP_NUM="$3"
START_TS="$4"
NOTE="${5:-}"

# --- 設定読み込み ---
STORY_DIR=$(get_config "paths.story")
STORY_DIR="${STORY_DIR:-story}"

CURRENT_ARC=$(get_config "episode.arc")
CURRENT_ARC="${CURRENT_ARC:-1}"

SPECS_CORE=$(get_config "paths.specs_core")
SPECS_CORE="${SPECS_CORE:-specs/core}"

SPECS_REF=$(get_config "paths.specs_reference")
SPECS_REF="${SPECS_REF:-specs/reference}"

CANON_ACTIVE=$(get_config "paths.canon_active")
CANON_ACTIVE="${CANON_ACTIVE:-canon/active}"

CANON_ARCHIVE=$(get_config "paths.canon_archive")
CANON_ARCHIVE="${CANON_ARCHIVE:-canon/archive}"

CANON_QUICK_REF=$(get_config "paths.canon_quick_ref")
CANON_QUICK_REF="${CANON_QUICK_REF:-canon/quick_ref.md}"

QA_REPORTS=$(get_config "paths.qa_reports")
QA_REPORTS="${QA_REPORTS:-qa/reports}"

OPEN_LOOPS=$(get_config "paths.open_loops")
OPEN_LOOPS="${OPEN_LOOPS:-meta/open_loops.md}"

PERF_LOG=$(get_config "paths.perf_log")
PERF_LOG="${PERF_LOG:-meta/perf_log.csv}"

# --- 自動取得 ---
TIMESTAMP=$(date -u +%Y-%m-%dT%H:%M:%SZ)
NOW_TS=$(date +%s)
ELAPSED=$(( NOW_TS - START_TS ))

BRANCH=$(git branch --show-current 2>/dev/null || echo "unknown")
HEAD_COMMIT=$(git rev-parse --short HEAD 2>/dev/null || echo "unknown")

# エピソード番号をゼロ埋め
EP_PADDED=$(printf "%03d" "$EP_NUM")

# story_chars
STORY_FILE="${STORY_DIR}/arc${CURRENT_ARC}/ep-${EP_PADDED}.md"
if [ -f "$STORY_FILE" ]; then
  STORY_CHARS=$(wc -c < "$STORY_FILE" | tr -d ' ')
else
  STORY_CHARS=0
fi

# specs_chars_total
SPECS_CHARS=0
for dir in "$SPECS_CORE" "$SPECS_REF"; do
  if [ -d "$dir" ] && ls "$dir"/*.md 1>/dev/null 2>&1; then
    COUNT=$(cat "$dir"/*.md | wc -c | tr -d ' ')
    SPECS_CHARS=$(( SPECS_CHARS + COUNT ))
  fi
done

# canon_chars_total
CANON_CHARS=0
if [ -f "$CANON_QUICK_REF" ]; then
  COUNT=$(wc -c < "$CANON_QUICK_REF" | tr -d ' ')
  CANON_CHARS=$(( CANON_CHARS + COUNT ))
fi
for dir in "$CANON_ACTIVE" "$CANON_ARCHIVE"; do
  if [ -d "$dir" ] && ls "$dir"/*.md 1>/dev/null 2>&1; then
    COUNT=$(cat "$dir"/*.md | wc -c | tr -d ' ')
    CANON_CHARS=$(( CANON_CHARS + COUNT ))
  fi
done

# qa_lines
QA_FILE="${QA_REPORTS}/ep-${EP_PADDED}-qa.md"
if [ -f "$QA_FILE" ]; then
  QA_LINES=$(wc -l < "$QA_FILE" | tr -d ' ')
else
  QA_LINES=0
fi

# open_loops_count
if [ -f "$OPEN_LOOPS" ]; then
  OPEN_LOOPS_COUNT=$(grep -c "^| LOOP-" "$OPEN_LOOPS") || OPEN_LOOPS_COUNT=0
else
  OPEN_LOOPS_COUNT=0
fi

# active_canon_count
if [ -d "$CANON_ACTIVE" ] && ls "$CANON_ACTIVE"/canon-*.md 1>/dev/null 2>&1; then
  ACTIVE_CANON=$(ls "$CANON_ACTIVE"/canon-*.md | wc -l | tr -d ' ')
else
  ACTIVE_CANON=0
fi

# --- CSV に追記 ---
echo "${TIMESTAMP},${TASK_ID},${PHASE},${EP_NUM},${ELAPSED},${BRANCH},${HEAD_COMMIT},${STORY_CHARS},${SPECS_CHARS},${CANON_CHARS},${QA_LINES},${OPEN_LOOPS_COUNT},${ACTIVE_CANON},${NOTE}" >> "$PERF_LOG"

echo "Logged: ${TASK_ID} / ${PHASE} / EP-${EP_PADDED} (${ELAPSED}s)"
