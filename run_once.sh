#!/bin/sh
# 手动执行一次（不影响常驻循环）：docker compose exec autologin /app/run_once.sh
exec python /app/autologin.py \
    -u "${USERNAME:?}" \
    -p "${PASSWORD:?}" \
    -d "${DRIVER_ADDR:-127.0.0.1:4444}" \
    -l "${LOGLEVEL:-INFO}"
