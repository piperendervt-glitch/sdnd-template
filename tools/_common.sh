#!/bin/bash
# _common.sh — SDND ツール共通関数
#
# 使い方:
#   source "$(dirname "$0")/_common.sh"
#
# 提供する関数:
#   get_config <key>         — sdnd-config.yaml から値を取得
#   resolve_project_root     — プロジェクトルートのパスを設定（$PROJECT_ROOT）
#
# 依存:
#   - grep, sed（POSIX 標準）
#   - sdnd-config.yaml がプロジェクトルートに存在すること
#
# 注意:
#   yq 等の YAML パーサーがインストールされている環境では
#   get_config を yq ベースに置き換えることを推奨する。
#   本実装は外部依存なしで動作する簡易パーサー。

set -euo pipefail

# --- プロジェクトルート解決 ---
resolve_project_root() {
  local script_dir
  script_dir="$(cd "$(dirname "${BASH_SOURCE[1]:-$0}")" && pwd)"
  PROJECT_ROOT="$(cd "$script_dir/.." && pwd)"
  export PROJECT_ROOT
}

# 自動実行
resolve_project_root

# --- 設定ファイルパス ---
CONFIG_FILE="${PROJECT_ROOT}/sdnd-config.yaml"

# --- get_config: YAML から値を取得する簡易パーサー ---
# ドット記法でネストしたキーをサポート（最大2階層）
#
# 使い方:
#   get_config "canon.active_window"    → 5
#   get_config "paths.story"            → story
#   get_config "paths.specs_core"       → specs/core
#
# 制限:
#   - 最大2階層のネストのみ対応（a.b まで）
#   - 値にコメント（# ...）が含まれる場合は自動除去
#   - 値が見つからない場合は空文字列を返す
get_config() {
  local key="$1"

  if [ ! -f "$CONFIG_FILE" ]; then
    echo ""
    return 0
  fi

  # ドットで分割
  local top="${key%%.*}"
  local sub="${key#*.}"

  if [ "$top" = "$sub" ]; then
    # トップレベルキー（ネストなし）
    grep -E "^${top}:" "$CONFIG_FILE" 2>/dev/null \
      | head -1 \
      | sed 's/^[^:]*:[[:space:]]*//' \
      | sed 's/[[:space:]]*#.*//' \
      | sed 's/^"\(.*\)"$/\1/' \
      | sed "s/^'\(.*\)'$/\1/"
  else
    # ネストしたキー（parent.child）
    # parent: セクションを見つけ、その配下の child: を取得
    sed -n "/^${top}:/,/^[^ ]/p" "$CONFIG_FILE" 2>/dev/null \
      | grep -E "^[[:space:]]+${sub}:" \
      | head -1 \
      | sed 's/^[^:]*:[[:space:]]*//' \
      | sed 's/[[:space:]]*#.*//' \
      | sed 's/^"\(.*\)"$/\1/' \
      | sed "s/^'\(.*\)'$/\1/"
  fi
}
