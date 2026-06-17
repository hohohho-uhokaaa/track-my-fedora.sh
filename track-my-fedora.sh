#!/bin/bash

# =====================================================================
# track-my-fedora.sh
# =====================================================================
# Fedora 44 のシステム構成を自動的に記録し、Git リポジトリで管理するスクリプト
#
# Description:
#   - ユーザーが手動でインストールしたパッケージを記録
#   - /etc 配下の変更された設定ファイルを検出
#   - /usr/local 配下のカスタムファイルを記録
#   - システムエラーを日記形式で記録
#   - Git で自動コミットし、GitHub と同期（設定されている場合）
#
# License: MIT
# =====================================================================

# 設定：構成情報を管理する Git リポジトリの配置ディレクトリ
REPO_DIR="$HOME/.local/share/fedora-snapshot"
MATRIX_FILE="$REPO_DIR/fedora_reco_matrix.txt"
DIARY_FILE="$REPO_DIR/system_error_diary.md"

# エラーが発生したら終了する
set -e

# セキュリティ警告
echo "⚠️  セキュリティに関する注意"
echo "このスクリプトはシステム構成情報を収集します。"
echo "機密情報が含まれる可能性があるため、GitHub に公開する際は注意してください。"
echo "プライベートリポジトリの使用を推奨します。"
echo ""

# 1. リポジトリの存在チェック＆ジェントルな自動初期化
if [ ! -d "$REPO_DIR" ]; then
    echo "🔧 Fedora の構成を記録するリポジトリの初回セットアップを実行中"
    echo "📁 '$REPO_DIR' に Git リポジトリを作成します"

    # 物理的なディレクトリ作成とGit初期化
    mkdir -p "$REPO_DIR"
    git init "$REPO_DIR" > /dev/null

    # システム全体の .gitconfig から名前とメアドをエレガントに抽出
    SYS_USER=$(git config --global user.name)
    SYS_EMAIL=$(git config --global user.email)

    # グローバル設定が空の場合のスマートなフォールバック
    [ -z "$SYS_USER" ] && SYS_USER="Fedora-Mechanic"
    [ -z "$SYS_EMAIL" ] && SYS_EMAIL="mechanic@localhost"

    cd "$REPO_DIR" || exit
    git config user.name "$SYS_USER"
    git config user.email "$SYS_EMAIL"

    echo ""
    echo "✅ リポジトリの初期化が完了しました。"
    echo "👤 ユーザー名: $SYS_USER"
    echo "📧 メールアドレス: $SYS_EMAIL"
    echo "====================================================================="
    echo ""
fi

# 2. 構成情報の抽出
echo "🔍 1/3 現在のFedora 44の構成情報を抽出中..."
cd "$REPO_DIR" || exit
{
  echo "# ====================================================================="
  echo "# Fedora 44 Tuned Blueprint (Generated: $(date '+%Y-%m-%d %H:%M:%S'))"
  echo "# ====================================================================="
  echo -e "\n[1. USER INSTALLED PACKAGES]\n$(dnf history userinstalled | grep -v 'インデックス')"
  echo -e "\n[2. ALTERED CONFIG FILES IN /etc]\n$(sudo rpm -Va | grep -E '^..5|^.......\?' | grep ' /etc/')"
  echo -e "\n[3. CUSTOM SCRIPTS AND ASSETS IN /usr/local]\n$(find /usr/local -type f 2>/dev/null)"
} > "$MATRIX_FILE" || { echo "❌ 構成情報の抽出に失敗しました"; exit 1; }

# 3. エラー日記の更新
echo "📝 2/3 Fedora のログから直近の重大イベントを本日の日記に記録中..."
if [ ! -f "$DIARY_FILE" ]; then
    echo -e "# 🛠️ Fedora 運用記録\n" > "$DIARY_FILE"
fi

TEMP_LOG=$(mktemp) || { echo "❌ 一時ファイルの作成に失敗しました"; exit 1; }
{
  echo -e "\n## 📅 スナップショット: $(date '+%Y-%m-%d %H:%M:%S')"
  echo "### 🚨 直近24時間のシステム重大エラー (Priority: Err以上)"
  sudo journalctl -p 3 --since "24 hours ago" --no-pager | tail -n 30

  echo -e "\n### 🔌 直近の不審な再起動・強制終了（気絶）の痕跡"
  sudo journalctl -b -0 -b -1 -b -2 -b -3 -b -4 --system | grep -E -i "failed to start|hardware error|amdgpu:.*fatal|kernel panic|corrupted" | tail -n 15
  echo -e "\n---\n"
} > "$TEMP_LOG" || { echo "❌ エラーログの取得に失敗しました"; rm -f "$TEMP_LOG"; exit 1; }

sed -i "2r $TEMP_LOG" "$DIARY_FILE" || { echo "❌ エラー日記の更新に失敗しました"; rm -f "$TEMP_LOG"; exit 1; }
rm -f "$TEMP_LOG"

# 4. Gitへの記録と自動コミット
echo "💾 3/3 Git リポジトリを更新中..."
git add fedora_reco_matrix.txt system_error_diary.md || { echo "❌ Git add に失敗しました"; exit 1; }

if ! git diff --cached --quiet; then
    echo "� 構成またはログに変更を検知しました。リポジトリを更新します..."
    git commit -m "Snapshot & Diary: $(date '+%Y-%m-%d %H:%M:%S')" || { echo "❌ Git commit に失敗しました"; exit 1; }
    echo "✨ ローカルリポジトリへのスナップショット保存が完了しました。"

    # GitHubリモート（origin）が設定されている場合は、自動でPush
    if git remote | grep -q "origin"; then
        echo "🚀 GitHub のリモートリポジトリへ自動同期（Push）を開始します..."
        echo "⚠️  注意: プライベートリポジトリを使用することを推奨します"
        git push -u origin main --force 2>/dev/null &
        echo "✅ Push をバックグラウンドで開始しました"
    fi
else
    echo "✅ 前回から構成に変更はなく、新たな重大エラーも検知されていません。システムは極めて平穏です。"
fi

echo ""
echo "🎉 スクリプトの実行が完了しました。"
exit 0