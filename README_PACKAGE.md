# ⚠️ 必读：手动把 ghcr.io 镜像设成 public

## 问题
GitHub Container Registry 默认把新 push 的镜像设成 **private**。
我已经在 GitHub Actions 里加了自动 PATCH visibility 到 public 的 step，但 API 返回 success 实际上没生效（可能是 endpoint 选错了）。

## 解决（一次性操作，2 分钟）

### 步骤 1：打开 package 设置页

访问（用你的 GitHub 账号登录）：
https://github.com/users/XMG-m/packages/container/infinite-canvas-v2/settings

如果 404，先访问 https://github.com/XMG-m?tab=packages 找到 `infinite-canvas-v2` 这个 package，点进去。

### 步骤 2：改 visibility 为 Public

1. 页面最下面 **Danger Zone**
2. 点 **Change package visibility**
3. 选择 **Public**
4. 输入 package 名 `infinite-canvas-v2` 确认
5. 点 **I understand, change package visibility**

### 步骤 3：验证

改完后等 1-2 分钟。然后在 PowerShell 跑：

```powershell
curl -I https://ghcr.io/v2/xmg-m/infinite-canvas-v2/manifests/v1.0.2
```

应该返回 `HTTP/1.1 401 Unauthorized`（不是 404）——说明镜像存在，只是 anonymous 还看不到（需要 token）—— 这是 ghcr.io 的特性：public 镜像**可以**匿名拉，但要 token。

测试拉取（在飞牛或本地有 docker 的机器）：
```bash
docker pull ghcr.io/xmg-m/infinite-canvas-v2:v1.0.2
```

## 一旦 visibility 是 public，所有 v* tag 都可以拉

之前所有 build 过的 tag：
- v1.0.2（最新）
- v1.0.1
- v1.0.0

都已经在 ghcr.io 上。改 visibility 后都能拉。

## 未来 build（main 分支 push / tag push）

已经 OK，会自动 build + push。改 visibility 后，下次 build 自动 public（如果 visibility 没回退）。

---

## 飞牛 / Docker 拉取命令

```bash
# 拉最新
docker pull ghcr.io/xmg-m/infinite-canvas-v2:latest

# 拉指定版本
docker pull ghcr.io/xmg-m/infinite-canvas-v2:v1.0.2

# 运行
docker run -d \
  --name infinite-canvas \
  -p 4000:4000 \
  -v $(pwd)/data:/app/data \
  -v $(pwd)/output:/app/output \
  -v $(pwd)/assets:/app/assets \
  ghcr.io/xmg-m/infinite-canvas-v2:latest

# 访问
http://<主机IP>:4000/
```