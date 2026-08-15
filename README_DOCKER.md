# Infinite-Canvas v2 — Docker 部署指南

> 适用：飞牛 NAS Container Station / Docker Desktop / Linux 服务器
> 端口：4000（保留原作者端口）
> 数据：data / output / assets 三个目录挂载持久化

---

## 1. 三种部署方式

### 方式 A：Docker Compose（推荐）

```bash
# 1. 克隆仓库
git clone https://github.com/XMG-m/infinite-canvas-v2.git
cd infinite-canvas-v2

# 2. 构建并启动
docker compose up -d

# 3. 访问
# 浏览器打开 http://<主机IP>:4000/

# 4. 查看日志
docker compose logs -f

# 5. 停止
docker compose down
```

### 方式 B：纯 Docker 命令

```bash
# 构建镜像
docker build -t infinite-canvas-v2:latest .

# 启动容器
docker run -d \
    --name infinite-canvas \
    --restart unless-stopped \
    -p 4000:4000 \
    -v $(pwd)/data:/app/data \
    -v $(pwd)/output:/app/output \
    -v $(pwd)/assets:/app/assets \
    infinite-canvas-v2:latest

# 访问 http://<主机IP>:4000/

# 查看日志
docker logs -f infinite-canvas
```

### 方式 C：拉取远程镜像

如果你已经把镜像推到 ghcr.io / Docker Hub / 阿里云镜像仓库：

```bash
# GitHub Container Registry（自动构建，⭐推荐）
docker pull ghcr.io/xmg-m/infinite-canvas-v2:latest

# 阿里云个人镜像示例
docker pull registry.cn-hangzhou.aliyuncs.com/<你的命名空间>/infinite-canvas-v2:latest

# Docker Hub
docker pull xmgm/infinite-canvas-v2:latest

# 启动（同方式 B）
docker run -d --name infinite-canvas \
    -p 4000:4000 \
    -v $(pwd)/data:/app/data \
    -v $(pwd)/output:/app/output \
    -v $(pwd)/assets:/app/assets \
    <镜像名>:latest
```

> **飞牛 Container Station 拉取 ghcr.io**：在 Container Station → 镜像 → 拉取 → 镜像名称填 `ghcr.io/xmg-m/infinite-canvas-v2:latest` 即可（无需认证）。

---

## 2. 飞牛 NAS Container Station 专属步骤

飞牛的 Container Station 是基于 Docker 的图形化容器管理界面。

### 步骤 1：登录飞牛 Web 管理

打开 `http://<飞牛IP>:8000/` → 登录 → 进入 Container Station。

### 步骤 2：创建项目

**方法 1：Compose 部署（推荐）**
1. 左侧菜单点 **Compose** → **项目** → **创建**
2. 项目名：`infinite-canvas`
3. 路径：选一个空目录（如 `/docker/infinite-canvas`）
4. 把 `docker-compose.yml` 内容粘贴到 Compose 编辑器
5. 点击 **部署** → 等待拉镜像 + 启动（约 2-5 分钟）

**方法 2：镜像拉取**
1. 左侧 **镜像** → **拉取** → 输入 `registry.cn-hangzhou.aliyuncs.com/<命名空间>/infinite-canvas-v2:latest`
2. 拉取后 → **容器** → **创建**
3. 端口映射：容器 4000 → 主机 4000
4. 路径映射：
   - `/docker/infinite-canvas/data` ↔ `/app/data`
   - `/docker/infinite-canvas/output` ↔ `/app/output`
   - `/docker/infinite-canvas/assets` ↔ `/app/assets`
5. 环境变量：`TZ=Asia/Shanghai`
6. 启动容器

### 步骤 3：访问

打开 `http://<飞牛IP>:4000/` 即可使用。

---

## 3. 构建并推送到远程镜像仓库

### Docker Hub 推送

```bash
# 登录（首次需要）
docker login

# 重新打 tag
docker tag infinite-canvas-v2:latest xmgm/infinite-canvas-v2:latest
docker tag infinite-canvas-v2:latest xmgm/infinite-canvas-v2:2.0.0

# 推送
docker push xmgm/infinite-canvas-v2:latest
docker push xmgm/infinite-canvas-v2:2.0.0
```

### 阿里云镜像仓库推送

```bash
# 1. 阿里云控制台创建个人实例：
#    https://cr.console.aliyun.com/
#    记下你的 "registry.cn-XXX.aliyuncs.com/命名空间/infinite-canvas-v2"

# 2. 登录
docker login registry.cn-hangzhou.aliyuncs.com

# 3. 打 tag
docker tag infinite-canvas-v2:latest registry.cn-hangzhou.aliyuncs.com/<命名空间>/infinite-canvas-v2:latest

# 4. 推送
docker push registry.cn-hangzhou.aliyuncs.com/<命名空间>/infinite-canvas-v2:latest
```

### 国内镜像加速（拉 python:3.12-slim 时）

如果 build 时拉 python:3.12-slim 慢，在 Dockerfile 顶部加镜像源：

```dockerfile
FROM docker.1ms.run/python:3.12-slim
# 或
# FROM docker.m.daocloud.io/python:3.12-slim
# 或
# FROM mirror.ghproxy.com/docker.io/library/python:3.12-slim
```

---

## 4. 数据持久化说明

| 容器内路径 | 主机路径 | 作用 |
|---|---|---|
| `/app/data` | `./data` | 画布元数据 / 资产库 / 提示词库 / 项目 / 全局配置 |
| `/app/output` | `./output` | 生成的图片 / 视频 / 音频 |
| `/app/assets` | `./assets` | 上传的资源 / 库文件 / 输入素材 |

**重要**：
- 删除容器时如果用 `docker compose down -v` 会同时删除 volume；只用 `down` 会保留主机目录里的数据。
- 如果你修改了 `data/` 内容（升级、迁移），需要 `docker compose restart infinite-canvas` 让容器重读。

---

## 5. 健康检查

`docker-compose.yml` 和 `Dockerfile` 都加了健康检查：
- 每 30 秒 `curl -fsS http://127.0.0.1:4000/api/app-info`
- 启动期 20 秒（给 Python 启动留时间）
- 失败 3 次标 unhealthy

查看健康状态：
```bash
docker ps
# STATUS 列：Up X minutes (healthy) 或 Up X minutes (unhealthy)

# 详细 health log
docker inspect --format='{{json .State.Health}}' infinite-canvas
```

---

## 6. 性能调优（飞牛）

`docker-compose.yml` 里有可选 `deploy.resources.limits`，根据你的飞牛配置：

```yaml
deploy:
  resources:
    limits:
      cpus: '2.0'    # 限制 2 个 CPU 核心
      memory: 4G     # 限制 4G 内存
```

如果飞牛 CPU 不强（ARM N5105 / J4125 等），可以注释掉这一段（不限制）。

---

## 7. 常见问题

### 7.1 端口 4000 被占用

修改 `docker-compose.yml`：
```yaml
ports:
  - "14000:4000"   # 主机 14000 → 容器 4000
```

### 7.2 数据目录权限问题

```bash
# 给数据目录权限
chmod -R 777 data output assets
```

### 7.3 时区不对

环境变量 `TZ=Asia/Shanghai` 已设置。如不生效，在 `docker-compose.yml` 加：
```yaml
volumes:
  - /etc/timezone:/etc/timezone:ro
  - /etc/localtime:/etc/localtime:ro
```

### 7.4 容器无法访问外网 API（apimart / fhl / 火山引擎等）

1. 检查 DNS：`docker exec infinite-canvas ping -c 2 google.com`
2. 确认主机能访问外网（防火墙）
3. 国内服务器可能需要加代理或镜像源

### 7.5 容器启动后立即退出

查看日志：
```bash
docker logs infinite-canvas
```

常见原因：
- 端口冲突
- main.py 报 ModuleNotFoundError（requirements.txt 不全）
- main.py 内部异常（可能是 data/ 子目录权限）

### 7.6 看不到图片/资源

确认 volume 映射正确，且主机目录有内容。如果首次启动主机目录为空，容器启动后会自动建子目录。

---

## 8. 更新版本

```bash
# 方法 A：拉新代码 + 重建镜像 + 重启
cd infinite-canvas-v2
git pull
docker compose up -d --build

# 方法 B：拉新镜像（已推 Docker Hub / 阿里云）
docker pull <registry>/infinite-canvas-v2:latest
docker compose down
docker compose up -d
```

---

## 9. 端口映射示例

| 服务 | 容器端口 | 主机端口 | 访问地址 |
|---|---|---|---|
| 主 Web | 4000 | 4000 | http://NAS-IP:4000 |
| 反代 (HTTPS) | 4000 | 443 | https://NAS-IP/ |

如果飞牛已经占用了 4000（少见），改用 14000/34000 等其他端口。

---

## 10. 工作流数据

`workflows/` 目录**不被 volume 覆盖**（因为没挂载），它从镜像里读取。

- 18 个内置工作流（main 分支已经包含）
- 自定义工作流：建议挂载 `./custom-workflows:/app/workflows/custom`

---

**更多帮助**：项目主仓库 https://github.com/XMG-m/infinite-canvas-v2