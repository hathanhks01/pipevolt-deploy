#!/bin/bash
# ================================================================
# update.sh - Chạy trên VPS để cập nhật lên phiên bản mới
# Lấy code mới nhất từ Git và tự động rebuild Docker images
# ================================================================

set -e

echo ""
echo "========================================"
echo "  PipeVolt Local Update & Rebuild"
echo "========================================"

cd /opt/pipevolt

# 1. Pull code mới nhất cho cấu hình deploy (nếu dùng repo riêng)
echo "[1/4] Pull cấu hình deploy..."
if [ -d .git ]; then
    git pull
fi

# 2. Pull code mới nhất của Backend và Frontend
echo "[2/4] Pull code mới nhất từ Git..."
if [ -d PipeVolt/.git ]; then
    echo "-> Cập nhật Backend..."
    cd PipeVolt && git pull && cd ..
fi

if [ -d PipeVolt_fe/.git ]; then
    echo "-> Cập nhật Frontend..."
    cd PipeVolt_fe && git pull && cd ..
fi

# 3. Rebuild và chạy lại container
echo "[3/4] Rebuild & Restart containers..."
docker compose up -d --build

# 4. Dọn dẹp các image rác (dangling images) sau khi build
echo "[4/4] Dọn dẹp docker images cũ..."
docker image prune -f

echo ""
echo "✅ Cập nhật và Rebuild thành công!"
echo "   Xem logs: docker compose logs -f"
echo ""
