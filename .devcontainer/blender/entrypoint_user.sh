#!/usr/bin/env bash
set -e

# WAYVNC_PORT is the externally published WebSocket port served by websockify
# (see ~/.config/sway/config). wayvnc itself listens on 127.0.0.1:5901 only.
export WAYVNC_PORT="${WAYVNC_PORT:-5900}"

CURRENT_DIR="$(dirname $0)"
. "$CURRENT_DIR/reload.sh"

# start wayland session for running browser instances
sway &
sway_pid=$!

# wait for sway to start and get the display socket
# `find`コマンドで、$XDG_RUNTIME_DIR/wayland-*の中から最初の1つを取得し、WAYLAND_DISPLAYに代入する。
echo "Waiting for sway to start..."
retry_count=0
max_retries=5
set +e
while [ -z "$WAYLAND_DISPLAY" ] && [ $retry_count -lt $max_retries ]; do
    sleep 1
    WAYLAND_DISPLAY=$(find "$XDG_RUNTIME_DIR"/wayland-* | head -n 1)
    ((retry_count++))
done
set -e
if [ -z "$WAYLAND_DISPLAY" ]; then
    echo "fatal: Sway not started! (display socket not found in $XDG_RUNTIME_DIR/wayland-*)"
    exit 1
fi
echo "Found WAYLAND_DISPLAY socket: $WAYLAND_DISPLAY"
export WAYLAND_DISPLAY

# sway/config で定義されている環境変数を読み込む。
source /tmp/sway-env
## Sway のセッションが開始されるまで待機する。
while [ "$(swaymsg -t get_seats | jq 'length')" -le 1 ]; do
    sleep 1
done

# blender の起動
export BLENDER_CUSTOM_SPLASH=/workspaces/development/.devcontainer/blender/sway/splash.png
user_exit=0
blender_pid=""

# 終了時の処理の定義
# set -e 下でも途中で抜けないよう、失敗し得るコマンドには || true を付ける。
cleanup() {
    user_exit=1
    echo "Stopping processes..."
    if [ -n "$blender_pid" ]; then
        kill -TERM "$blender_pid" 2>/dev/null || true
        while ps -p "$blender_pid" > /dev/null 2>&1; do sleep 1; done
    fi
    kill "$sway_pid" 2>/dev/null || true
    while ps -p "$sway_pid" > /dev/null 2>&1; do sleep 1; done
    echo "Done."
}

# プロセスの終了(TERM)やINT(CTRL+C)を検知して、cleanup関数を実行する。
# ループより前に設定しないと、ループ中のシグナルを処理できない。
trap cleanup TERM INT

# Blender が終了したら、ユーザーが停止するまで再起動する。
while [ "$user_exit" -eq 0 ]; do
    init_repository || echo "warning: hot reload setup failed" >&2
    init_mcp_addon || echo "warning: MCP add-on setup failed" >&2
    # start_hotreload の実行中に停止された場合は、Blender を起動しない。
    # MCP アドオンはオンラインアクセスが無効だとサーバーを起動しないため、--online-mode を付ける。
    blender/blender --online-mode --addons "${HOTLOAD_MODULE},${MCP_MODULE}" &> development/output-${SERVICE_NAME}.log &
    blender_pid=$!
    # Blender の異常終了やシグナルによる中断で set -e が発動しないようにする。
    wait "$blender_pid" || true
done
