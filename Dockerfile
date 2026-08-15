# Infinite-Canvas v2 Docker 镜像
# --------------------------------------------------------
# 原作者 Dockerfile 基础上增强：
# - 加健康检查
# - 加时区
# - 加 curl（健康检查用）
# - 创建 data/ output/ assets/ 目录（运行时数据 + 持久化卷）
# - 保留原作者 PORT=4000

FROM python:3.12-slim

# 时区 + locale
ENV TZ=Asia/Shanghai \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

# 工作目录
WORKDIR /app

# 安装 curl（健康检查）+ tzdata（时区）+ 字体（Pillow 字体）
# ca-certificates 用于 https 远程 API 调用
RUN apt-get update && apt-get install -y --no-install-recommends \
        curl \
        ca-certificates \
        tzdata \
        fonts-noto-cjk \
        fonts-wqy-microhei \
    && ln -sf /usr/share/zoneinfo/$TZ /etc/localtime \
    && echo $TZ > /etc/timezone \
    && rm -rf /var/lib/apt/lists/* \
    && fc-cache -fv

# 复制依赖文件
COPY requirements.txt .

# 安装 Python 依赖
RUN pip install --no-cache-dir -r requirements.txt

# 复制应用代码
COPY static/ ./static/
COPY workflows/ ./workflows/
COPY main.py .
COPY VERSION ./

# 创建运行时数据目录（持久化卷会覆盖这些目录）
RUN mkdir -p /app/data /app/output /app/assets \
    && chmod 777 /app/data /app/output /app/assets

# 原作者端口配置（保留）
ENV HOST=0.0.0.0
ENV PORT=4000

# 暴露端口
EXPOSE 4000

# 健康检查
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
    CMD curl -fsS http://127.0.0.1:4000/api/app-info || exit 1

# 启动命令（生产模式，无 reload）
CMD ["python", "main.py"]