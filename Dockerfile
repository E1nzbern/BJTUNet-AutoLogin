# 单容器：官方 selenium 镜像（自带 Chromium + ChromeDriver + python3.12 + pip + curl）
# 说明：本机直连 Docker Hub 及各大镜像站都被限速/拒绝，所以复用本机已有的镜像；
#       网络恢复后可换轻量基底：BASE_IMAGE=docker.io/library/python:3.11-slim …
ARG BASE_IMAGE=selenium/standalone-chromium:latest
FROM ${BASE_IMAGE}

# 基础镜像默认是非 root（seluser），切到 root 以便 pip 写入 /opt/venv、写日志目录
USER root

ENV PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    TZ=Asia/Shanghai

WORKDIR /app

# 国内网络走清华源（可用 --build-arg PIP_INDEX_URL=… 覆盖）
ARG PIP_INDEX_URL=https://pypi.tuna.tsinghua.edu.cn/simple
COPY requirements.txt /app/requirements.txt
RUN python3 -m pip install -i "$PIP_INDEX_URL" --break-system-packages -r /app/requirements.txt

COPY autologin.py /app/autologin.py
COPY loop.sh /app/loop.sh
COPY run_once.sh /app/run_once.sh
RUN chmod +x /app/loop.sh /app/run_once.sh

# 交给镜像自带的 supervisord 托管：浏览器和登录循环两个进程
COPY supervisord-autologin.conf /etc/supervisor/conf.d/autologin.conf

# 保留基础镜像的 ENTRYPOINT（/opt/bin/entry_point.sh → supervisord）
