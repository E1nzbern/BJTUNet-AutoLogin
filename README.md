# AutoLogin

北京交通大学校园网自动登录（Selenium + 无头 Chromium），单容器运行。

## 结构

一个容器里同时跑「浏览器」和「登录循环」，由镜像自带的 supervisord 托管：

```
入口 /opt/bin/entry_point.sh → supervisord
    ├── xvfb                  虚拟显示
    ├── selenium-standalone   Chromium + WebDriver (:4444)
    └── autologin             /app/loop.sh → 每 INTERVAL 秒跑一次 autologin.py
```

| 文件 | 说明 |
| --- | --- |
| `docker-compose.yml` | 单服务；`restart: unless-stopped` + healthcheck |
| `Dockerfile` | 在官方 selenium 镜像上装 selenium 包与业务脚本 |
| `loop.sh` | 等浏览器就绪 → 周期执行 → 日志超 10MB 轮转（由 supervisord 托管，崩溃自愈） |
| `run_once.sh` | 手动跑一次，不影响常驻循环 |
| `supervisord-autologin.conf` | 把 loop.sh 注册进 supervisord |
| `autologin.py` | 登录脚本本体（逻辑未改动） |
| `.env` / `.env.example` | 账号密码、间隔、日志级别（`.env` 不入库） |
| `logs/autologin.log` | 运行日志 |

## 使用

```bash
cp .env.example .env        # 首次：填写学号和密码
docker compose up -d --build
docker compose ps           # 等 STATUS 出现 (healthy)
tail -f logs/autologin.log  # 脚本日志
```

## 常用操作

```bash
docker compose up -d                    # 启动 / 应用 .env 变更
docker compose restart autologin        # 重启
docker compose down                     # 停止
docker compose logs -f autologin        # 容器（supervisord/selenium）日志
tail -f logs/autologin.log              # 登录脚本日志
docker compose exec autologin /app/run_once.sh              # 立刻手动登录一次
docker compose exec autologin supervisorctl -c /etc/supervisord.conf status  # 进程状态
```

### 改执行间隔 / 日志级别

编辑 `.env` 后 `docker compose up -d` 生效：

```
AUTOLOGIN_INTERVAL=7200      # 秒，默认 2 小时
AUTOLOGIN_LOGLEVEL=INFO
```

## 说明

- 浏览器只在容器内 `127.0.0.1:4444` 提供，不暴露到宿主机（原来是 8888→4444）。
- 原 cron 任务已移除；容器 `restart: unless-stopped` + docker 开机自启，重启机器后自动恢复。
- Chromium 需要较大的 `/dev/shm`，compose 里已设 `shm_size: 2g`。
- 镜像基底：本机直连 Docker Hub 与各镜像站都被限速（几十 KB/s 或直接报错），所以
  默认用本机已有的 `selenium/standalone-chromium:latest`（自带 python3.12 + pip + curl），
  pip 走清华源。网络恢复后可换成轻量基底：

  ```bash
  BASE_IMAGE=docker.io/library/python:3.11-slim docker compose build
  ```
  注意那样就得自己提供 Chromium/ChromeDriver，或改回双容器方案。
- 旧的 `AutoLoginEnv/`（宿主 venv）已不再使用，可删除。
