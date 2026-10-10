#!/bin/bash
set -e

echo "=== 1/3 Останавливаем Docker-контейнеры ==="
cd ~/Documents/Repos/Personal/kids-media-server
docker compose down || true

echo "=== 2/3 Подготавливаем базу данных (VACUUM и Checkpoint) ==="
sqlite3 config/pinchflat/db/pinchflat.db "PRAGMA wal_checkpoint(TRUNCATE);" || true
sqlite3 config/pinchflat/db/pinchflat.db "VACUUM;" || true
if [ -f "config/jellyfin/data/jellyfin.db" ]; then
    sqlite3 config/jellyfin/data/jellyfin.db "PRAGMA wal_checkpoint(TRUNCATE);" || true
fi

echo "=== 3/3 Синхронизируем файлы на Яндекс.Диск ==="
TARGET_DIR="$HOME/Yandex.Disk.localized/kids-media-server-export"
mkdir -p "$TARGET_DIR"

# Используем rsync вместо rm + cp, чтобы не заставлять Яндекс.Диск 
# заново выгружать 33 ГБ видео в облако при каждом запуске экспорта.
# Будут скопированы только новые/измененные файлы.
rsync -av --delete --exclude '.git/' ./ "$TARGET_DIR/"

echo "====================================================="
echo "✅ Успешно! Проект синхронизирован с $TARGET_DIR."
echo "⏳ Дождитесь окончания загрузки в облако (Яндекс.Диск)."
echo "После этого можно запускать run_me.cmd на Windows!"
echo "====================================================="
