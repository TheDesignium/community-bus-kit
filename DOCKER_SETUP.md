# Docker環境セットアップガイド

このガイドでは、Docker Composeを使用してコミュニティバス運行支援キットをローカル環境で実行する手順を説明します。

## 前提条件

- Docker Desktop（またはDocker Engine）がインストール済み
- Docker Compose v1.29以上がインストール済み

## クイックスタート

### 1. プロジェクトルートに移動

```bash
cd /Users/slep/Documents/project/community-bus-kit
```

### 2. Docker Composeで起動

```bash
docker-compose up -d
```

初回実行時はイメージのビルドとコンテナの起動に数分かかります。

### 3. アプリケーションへのアクセス

ブラウザで以下のURLにアクセス：

```
http://localhost:8080
```

### 4. ログの確認

```bash
# アプリケーションのログ
docker-compose logs -f app

# PostgreSQLのログ
docker-compose logs -f postgres

# Redisのログ
docker-compose logs -f redis
```

## 構成

### サービス一覧

| サービス | ポート | 説明 |
|---|---|---|
| **app** | 8080 | Spring Boot アプリケーション |
| **postgres** | 5432 | PostgreSQL 16 |
| **redis** | 6379 | Redis 7 |
| **daily-daiya-batch** | - | 日毎便ダイヤ作成バッチ（手動実行） |
| **gtfs-rt-batch** | - | GTFS-Realtime出力バッチ（手動実行） |

### 初期化スクリプト

PostgreSQL起動時に以下のスクリプトが自動実行されます：

- `create_table.sql` - テーブル作成
- `insert_default_data.sql` - 初期データ挿入

## よく使うコマンド

### コンテナの停止

```bash
docker-compose down
```

### コンテナの再起動

```bash
docker-compose restart
```

### 特定のサービスを再起動

```bash
docker-compose restart app
```

### ボリュームを含めて削除（データベースもリセット）

```bash
docker-compose down -v
```

### コンテナの状態確認

```bash
docker-compose ps
```

## バッチ処理の実行

バッチ処理は手動で実行するように設定されています（`profiles: batch`）。

### 日毎便ダイヤ作成バッチの実行

運行カレンダーに基づいて日毎の便ダイヤを自動作成します。

```bash
docker-compose --profile batch run daily-daiya-batch
```

### GTFS-Realtime出力バッチの実行

車両動態情報を取得し、GTFS Realtime形式で出力します。

```bash
docker-compose --profile batch run gtfs-rt-batch
```

### バッチのログ確認

```bash
# 日毎便ダイヤ作成バッチ
docker-compose logs daily-daiya-batch

# GTFS-Realtime出力バッチ
docker-compose logs gtfs-rt-batch
```

### バッチ処理の自動化

cronで定期的に実行する場合：

```bash
# crontab -e で以下を追加
# 毎日0時に日毎便ダイヤ作成バッチを実行
0 0 * * * cd /Users/slep/Documents/project/community-bus-kit && docker-compose --profile batch run daily-daiya-batch

# 5分ごとにGTFS-Realtime出力バッチを実行
*/5 * * * * cd /Users/slep/Documents/project/community-bus-kit && docker-compose --profile batch run gtfs-rt-batch
```

## トラブルシューティング

### ポート競合エラー

ポート8080、5432、6379が既に使用されている場合は、`docker-compose.yml`のポート番号を変更してください：

```yaml
ports:
  - "8081:8080"  # ホスト側を8081に変更
```

### データベース接続エラー

PostgreSQLの起動を待つため、アプリケーションが自動的にリトライします。
ヘルスチェックが完了するまで数秒待機してください。

### イメージの再ビルド

キャッシュをクリアして再ビルドする場合：

```bash
docker-compose build --no-cache
docker-compose up -d
```

## 設定のカスタマイズ

### Google Maps API キー

`pom.xml`のLOCALプロファイルで設定してください：

```xml
<google.maps.api.key>YOUR_GOOGLE_MAPS_API_KEY</google.maps.api.key>
```

その後、アプリケーションを再起動：

```bash
docker-compose restart app
```

### メール送信設定

AWS SESを使用する場合は、`pom.xml`で設定：

```xml
<aws.ses.from.email>your-email@example.com</aws.ses.from.email>
<system.admin.email>admin@example.com</system.admin.email>
```

### データベース認証情報

`docker-compose.yml`で変更可能：

```yaml
environment:
  POSTGRES_USER: app_user
  POSTGRES_PASSWORD: app_password
  POSTGRES_DB: mlit_community_bus_kit
```

## データベースへの直接接続

PostgreSQLに直接接続する場合：

```bash
docker-compose exec postgres psql -U app_user -d mlit_community_bus_kit
```

## バックアップ・リストア

### バックアップ取得

```bash
docker-compose exec postgres pg_dump -U app_user mlit_community_bus_kit > backup.sql
```

### リストア

```bash
docker-compose exec -T postgres psql -U app_user mlit_community_bus_kit < backup.sql
```

## 本番環境への移行

このセットアップは**開発・検証用**です。本番環境では以下の対応が必要です：

- データベースの分離（RDS推奨）
- ネットワークセキュリティの強化
- ログの永続化設定
- バックアップ戦略の実装
- SSL/TLS通信の設定

詳細は`devMan.md`を参照してください。
