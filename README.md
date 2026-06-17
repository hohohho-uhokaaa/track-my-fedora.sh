# track-my-fedora.sh

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Shell Script](https://img.shields.io/badge/Shell-Bash-green.svg)](https://www.gnu.org/software/bash/)
[![Fedora](https://img.shields.io/badge/OS-Fedora%2044-blue.svg)](https://getfedora.org/)

Fedora 44 のシステム構成を自動的に記録し、Git リポジトリでバージョン管理するスクリプトです。環境の再構築やトラブルシューティングを容易にするために、パッケージ情報、設定ファイルの変更、システムエラーを定期的にスナップショットとして保存します。

## 目的

このスクリプトの主な目的は以下の通りです：

- **環境のバックアップ**: 手動でインストールしたパッケージや変更した設定ファイルを記録し、マシン更换時に環境を復元できるようにする
- **トラブルシューティング支援**: システムエラーを日記形式で記録し、問題発生時に履歴を追跡できるようにする
- **変更履歴の可視化**: Git を使用して構成変更の履歴を管理し、いつ何を変更したかを把握できるようにする

## 処理内容

スクリプトは以下の処理を順番に実行します：

### 1. リポジトリの初期化（初回のみ）

- `~/.local/share/fedora-snapshot` に Git リポジトリを作成
- グローバル Git 設定からユーザー名とメールアドレスを取得し、リポジトリ用の Git 設定を構成
- 設定がない場合はデフォルト値（Fedora-Mechanic / mechanic@localhost）を使用

### 2. 構成情報の抽出

以下の情報を `fedora_reco_matrix.txt` に保存します：

- **ユーザーインストールパッケージ**: `dnf history userinstalled` で取得した手動インストール済みパッケージ一覧
- **変更された設定ファイル**: `rpm -Va` で検出した `/etc` 配下の変更された設定ファイル
- **カスタムファイル**: `/usr/local` 配下のカスタムスクリプトやアセット

### 3. エラー日記の更新

以下の情報を `system_error_diary.md` に追加します：

- **直近24時間のシステム重大エラー**: priority 3（Err）以上のエラーログ（最新30行）
- **不審な再起動・強制終了の痕跡**: 過去5回のブートログから、ハードウェアエラーやカーネルパニックなどの痕跡を検出（最新15行）

### 4. Git への記録と自動コミット

- 変更があれば自動的に Git コミットを実行
- GitHub リモート（origin）が設定されている場合は、自動で push を実行（バックグラウンドで非同期実行）

## 使い方

### インストール

```bash
# スクリプトを適当な場所に配置
cp track-my-fedora.sh ~/.local/bin/
chmod +x ~/.local/bin/track-my-fedora.sh
```

### 手動実行

```bash
# スクリプトを直接実行
~/.local/bin/track-my-fedora.sh
```

### 定期実行の設定（推奨）

cron で定期的に実行することを推奨します：

```bash
# crontab を編集
crontab -e

# 毎日午前0時に実行する例
0 0 * * * ~/.local/bin/track-my-fedora.sh

# 毎日午前9時に実行する例
0 9 * * * ~/.local/bin/track-my-fedora.sh
```

### GitHub と連携する場合

リポジトリを GitHub と連携させると、自動でバックアップがクラウドに保存されます：

```bash
cd ~/.local/share/fedora-snapshot
git remote add origin https://github.com/USERNAME/REPO.git
git branch -M main
git push -u origin main
```

## リポジトリ構造

スクリプトは `~/.local/share/fedora-snapshot` に Git リポジトリを作成し、以下のファイルを管理します：

- `fedora_reco_matrix.txt` - システム構成情報（パッケージ、設定ファイル、カスタムファイル）
- `system_error_diary.md` - システムエラー日記（日次スナップショット）

## 環境復元

他のマシンで同じ環境を再構築する場合：

### パッケージの復元

```bash
# マトリクスファイルから手動インストールしたパッケージを復元する
sudo dnf install $(grep -A 100 "USER INSTALLED PACKAGES" ~/.local/share/fedora-snapshot/fedora_reco_matrix.txt | grep -E '^[a-zA-Z0-9]' | awk '{print $1}')
```

### 設定ファイルの復元

`fedora_reco_matrix.txt` の `[2. ALTERED CONFIG FILES IN /etc]` セクションを確認し、必要な設定ファイルを新しい環境に適用してください。

## AI によるトラブルシューティング

システムに問題が発生した場合、`fedora_reco_matrix.txt` と `system_error_diary.md` を AI（ChatGPT、Gemini、Claude など）に読み込ませることで、問題の原因を特定し解決策を提案してもらうことができます。

### 手順

1. 以下の2つのファイルを開きます：
   - `~/.local/share/fedora-snapshot/fedora_reco_matrix.txt`
   - `~/.local/share/fedora-snapshot/system_error_diary.md`

2. AI チャットに以下のプロンプトを入力し、ファイルの内容を貼り付けます：

```
高度にチューニングされた Fedora 44 環境でローカルLLMや各種GPUアクセラレーションを運用しているユーザーです。システムに問題が発生しました。

以下の2つのファイルを分析してください：
1. fedora_reco_matrix.txt - システム構成情報（パッケージ、設定ファイル、カスタムファイル）
2. system_error_diary.md - システムエラー日記

腕利きのPC整備士、およびLinuxカーネルのスペシャリストの視点から、原因をディープに診断し、「この設定の、どこの行をどう修正・変更すべきか」をピンポイントで指示してください。

【fedora_reco_matrix.txt の内容】
（ここにファイルの内容を貼り付け）

【system_error_diary.md の内容】
（ここにファイルの内容を貼り付け）
```

3. AI からの分析結果に基づいて、提案された修正を適用します

### Git 履歴との組み合わせ

さらに詳細な分析が必要な場合は、Git の履歴も合わせて提供すると効果的です：

```bash
# 前回からの設定変更の差分を取得
git -C ~/.local/share/fedora-snapshot diff HEAD~1 HEAD
```

この差分情報も AI に提供することで、どの変更が問題を引き起こしたかを特定しやすくなります。

## メリット

- **環境の再構築が容易**: マシン更换時に手動でインストールしたパッケージや設定を簡単に復元できる
- **トラブルシューティングの効率化**: システムエラーの履歴が記録されているため、問題発生時に原因を特定しやすい
- **変更履歴の可視化**: Git の履歴機能でいつ何を変更したかを追跡できる
- **自動化**: 定期実行を設定することで、手動作業なしで常に最新のスナップショットを保持できる
- **クラウドバックアップ**: GitHub と連携することで、ローカルディスクの故障時にもデータを保護できる

## デメリット

- **ディスク容量の消費**: 履歴を保持するため、ディスク容量を消費する（定期的なクリーンアップが必要な場合あり）
- **実行時間**: システム情報の収集に数秒〜数十秒かかる場合がある
- **権限要件**: 一部のコマンド（`rpm -Va`、`journalctl`）で sudo 権限が必要なため、実行時にパスワード入力が求められる場合がある
- **プライバシー**: インストール済みパッケージや設定ファイルに機密情報が含まれる場合、GitHub に公開する際は注意が必要
- **Fedora 44 専用**: スクリプトは Fedora 44 を前提として設計されており、他のディストリビューションでは動作しない可能性がある

## 注意点

- スクリプト実行時に sudo パスワードを要求される場合があります（`rpm -Va`、`journalctl` の実行のため）
- GitHub にプライベートリポジトリを作成することを推奨します（システム構成情報には機密情報が含まれる可能性があるため）
- 定期的に古い履歴をクリーンアップすることを推奨します（ディスク容量の節約のため）

## セキュリティに関する注意

このスクリプトはシステム構成情報を収集します。以下の点に注意してください：

- **機密情報**: インストール済みパッケージや設定ファイルに機密情報が含まれる場合があります
- **公開リポジトリ**: GitHub に公開する際は、機密情報が含まれていないことを確認してください
- **プライベートリポジトリ**: システム構成情報を GitHub に保存する場合は、プライベートリポジトリの使用を強く推奨します
- **sudo 権限**: スクリプトは sudo 権限を必要とするコマンドを実行します

## 前提条件

- Fedora 44
- Bash
- Git
- dnf パッケージマネージャー
- sudo 権限（一部コマンドの実行に必要）

## 貢献

バグ報告、機能要望、プルリクエストを歓迎します。Issue を作成する前に、既存の Issue を確認してください。

## サポート

問題が発生した場合は、GitHub Issues を使用して報告してください。できるだけ詳細な情報（エラーメッセージ、実行環境、再現手順）を含めてください。

## ライセンス

本スクリプトは MIT ライセンスの下で提供されています。詳細は [LICENSE](LICENSE) ファイルを参照してください。
