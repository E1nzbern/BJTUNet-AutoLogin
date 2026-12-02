#!/bin/sh
# 常驻循环：等浏览器就绪 → 每 INTERVAL 秒执行一次 autologin.py → 日志轮转
# 由容器内 supervisord 托管（见 supervisord-autologin.conf），崩溃会被自动拉起
set -u

: "${USERNAME:?环境变量 USERNAME 未设置（请填写 .env 中的 AUTOLOGIN_USER）}"
: "${PASSWORD:?环境变量 PASSWORD 未设置（请填写 .env 中的 AUTOLOGIN_PASSWORD）}"
DRIVER="${DRIVER_ADDR:-127.0.0.1:4444}"
INTERVAL="${INTERVAL:-7200}"
LOGLEVEL="${LOGLEVEL:-INFO}"
LOG="/app/logs/autologin.log"

mkdir -p "$(dirname "$LOG")" 2>/dev/null || LOG="/tmp/autologin.log"
touch "$LOG" 2>/dev/null || LOG="/tmp/autologin.log"

rotate() {
    if [ -f "$LOG" ] && [ "$(stat -c%s "$LOG" 2>/dev/null || echo 0)" -gt 10485760 ]; then
        mv -f "$LOG" "$LOG.1"
    fi
}

run() {
    rotate
    echo "[$(date '+%F %T')] ==== 开始执行 ====" >>"$LOG"
    if python /app/autologin.py -u "$USERNAME" -p "$PASSWORD" -d "$DRIVER" -l "$LOGLEVEL" >>"$LOG" 2>&1; then
        echo "[$(date '+%F %T')] ==== 执行成功 ====" >>"$LOG"
    else
        echo "[$(date '+%F %T')] ==== 执行失败（退出码 $?）====" >>"$LOG"
    fi
}

trap 'echo "[$(date "+%F %T")] 收到停止信号，退出" >>"$LOG"; exit 0' TERM INT

echo "[$(date '+%F %T')] 等待 WebDriver (http://$DRIVER/status) 就绪 ..." >>"$LOG"
until curl -sf --max-time 5 "http://$DRIVER/status" >/dev/null 2>&1; do
    sleep 5
done
echo "[$(date '+%F %T')] WebDriver 已就绪，间隔 ${INTERVAL}s 执行一次。" >>"$LOG"

while :; do
    run
    echo "[$(date '+%F %T')] 休眠 ${INTERVAL}s" >>"$LOG"
    sleep "$INTERVAL" &
    wait $!
done
