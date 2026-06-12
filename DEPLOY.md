# 🚀 PipeVolt - Hướng dẫn Deploy trực tiếp trên Linux Server (Build Cục bộ)

Tài liệu này hướng dẫn cách deploy hệ thống PipeVolt bằng cách build Docker images trực tiếp trên máy chủ Linux (VPS/VM), không cần sử dụng Docker Hub registry.

---

## Cấu trúc thư mục trên server

Thư mục làm việc chính trên VPS sẽ là `/opt/pipevolt/` có cấu trúc như sau:

```
/opt/pipevolt/
├── docker-compose.yml        ← File chính cấu hình dịch vụ (chạy trực tiếp build)
├── .env                      ← Cấu hình bí mật (tạo từ .env.example)
├── update.sh                 ← Script tự động cập nhật code từ Git & rebuild
├── nginx/
│   └── nginx.conf            ← Cấu hình Nginx Reverse Proxy điều hướng
├── PipeVolt/                 ← Git Repo Backend (chứa source code và Dockerfile)
│   ├── Dockerfile
│   └── ...
└── PipeVolt_fe/              ← Git Repo Frontend (chứa source code và Dockerfile)
    ├── Dockerfile
    ├── nginx-fe.conf
    └── ...
```

---

## Bước 1: Cài đặt Docker & Tăng bộ nhớ ảo (Swap Space) trên VPS

### 1.1. Cài đặt Docker
Chạy các lệnh sau trên VPS (Ubuntu/Debian) để cài đặt Docker và cấp quyền:

```bash
# Cập nhật hệ thống và cài đặt Docker
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER
newgrp docker

# Kiểm tra hoạt động
docker --version
docker compose version
```

### 1.2. Tạo bộ nhớ ảo Swap (Rất quan trọng)
> [!IMPORTANT]
> Việc build ứng dụng React (Vite) và .NET Core đòi hỏi khá nhiều bộ nhớ RAM (thường tối thiểu 2GB-3GB). Nếu VPS của bạn chỉ có 1GB - 2GB RAM, quá trình build có thể làm treo VPS hoặc lỗi Out of Memory (OOM). 
> Hãy thêm Swap memory để đảm bảo việc build chạy mượt mà:

```bash
# Tạo file swap dung lượng 4GB
sudo fallocate -l 4G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile

# Thiết lập tự động nhận Swap khi khởi động lại VPS
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab

# Kiểm tra dung lượng Swap đã nhận
free -h
```

---

## Bước 2: Chuẩn bị Thư mục và Clone Code lên VPS

1. Tạo thư mục chứa dự án và phân quyền:
```bash
sudo mkdir -p /opt/pipevolt
sudo chown -R $USER:$USER /opt/pipevolt
cd /opt/pipevolt
```

2. Clone 2 repo Git (Backend & Frontend) vào đúng vị trí:
```bash
# Clone Backend vào thư mục PipeVolt
git clone <URL_REPO_BACKEND> PipeVolt

# Clone Frontend vào thư mục PipeVolt_fe
git clone <URL_REPO_FRONTEND> PipeVolt_fe
```

3. Copy các file cấu hình deploy ở thư mục gốc máy local lên VPS (nếu bạn không lưu chúng trên repo deploy riêng):
- File: `docker-compose.yml`, `update.sh`, `nginx/nginx.conf`, `.env.example`
- Bạn có thể dùng SCP, SFTP (WinSCP, FileZilla, MobaXterm) hoặc tạo trực tiếp bằng `nano` trên VPS.

---

## Bước 3: Cấu hình Môi trường `.env`

Tạo file cấu hình môi trường từ template:

```bash
cd /opt/pipevolt
cp .env.example .env
nano .env   # Điền thông tin thực tế cho môi trường Production
```

Nội dung file `.env` cần chỉnh sửa:
```ini
DB_PASSWORD=MậtKhauDBManh123@   # Mật khẩu quản trị SQL Server
JWT_KEY=chuoi_secret_key_dai_hon_32_ky_tu_nhe  # Key ký mã JWT
GOOGLE_CLIENT_ID=...
GOOGLE_CLIENT_SECRET=...
OPENAI_API_KEY=...
```

---

## Bước 4: Khởi chạy và Build Docker cục bộ

Lần đầu chạy, Docker Compose sẽ tải các base-image (Node, .NET SDK, SQL Server, Nginx) về máy chủ và tự động biên dịch toàn bộ source code của FE & BE:

```bash
cd /opt/pipevolt

# Build và chạy ngầm (Detached mode)
docker compose up -d --build
```

### Theo dõi quá trình khởi chạy:
```bash
# Xem logs tổng hợp của dự án
docker compose logs -f

# Hoặc xem log riêng lẻ từng dịch vụ
docker compose logs -f api
docker compose logs -f fe
```

---

## Bước 5: Cập nhật hệ thống tự động (Khi có Code mới)

Bạn chỉ cần push code của Frontend / Backend lên Git của bạn. Sau đó lên VPS chạy script `update.sh` đã chuẩn bị sẵn để tự động kéo code mới nhất và rebuild lại ứng dụng:

```bash
cd /opt/pipevolt
chmod +x update.sh
./update.sh
```

---

## Thêm cấu hình bảo mật HTTPS với Let's Encrypt (Certbot)

Để sử dụng HTTPS tên miền của bạn (ví dụ: `pipevolt.com`):

1. Cài đặt Certbot trên VPS:
```bash
sudo apt update
sudo apt install certbot -y
```

2. Tạm dừng Nginx để Certbot dùng cổng 80 lấy SSL Certificate:
```bash
docker compose stop nginx
```

3. Tạo chứng chỉ SSL (Thay thế bằng domain thực tế của bạn):
```bash
sudo certbot certonly --standalone -d pipevolt.com -d www.pipevolt.com
```

4. Tạo liên kết chứng chỉ vào thư mục cấu hình Nginx của dự án:
```bash
mkdir -p /opt/pipevolt/nginx/ssl
sudo cp /etc/letsencrypt/live/pipevolt.com/fullchain.pem /opt/pipevolt/nginx/ssl/
sudo cp /etc/letsencrypt/live/pipevolt.com/privkey.pem /opt/pipevolt/nginx/ssl/
```

5. Cập nhật cấu hình Nginx: Mở file [nginx/nginx.conf](file:///d:/pipevoltPrj/nginx/nginx.conf), bỏ comment phần HTTPS (port 443) và cấu hình đường dẫn SSL.

6. Chạy lại Nginx:
```bash
docker compose up -d nginx
```

---

## Các lệnh quản trị hữu ích

```bash
# Kiểm tra danh sách các dịch vụ đang chạy
docker compose ps

# Khởi động lại dịch vụ Backend
docker compose restart api

# Dừng tất cả dịch vụ
docker compose down

# Dừng và xóa toàn bộ dữ liệu (Chú ý: Mất toàn bộ DB SQL Server)
docker compose down -v

# Giải phóng bộ nhớ đệm Docker
docker system prune -f
```
