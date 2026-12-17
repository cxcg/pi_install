#!/usr/bin/env bash
set -euo pipefail

REPO_RAW_BASE="https://raw.githubusercontent.com/cxcg/pi_install/${PI_INSTALL_BRANCH:-main}"
PROFILE="core"
SKIP_PI=0
SYNC_AGENTS=0
DRY_RUN=0

usage() {
  cat <<'EOF'
Usage: install.sh [options]
  --profile <core|full>   选择插件清单（默认: core）
  --skip-pi               跳过 Pi 本体安装/更新，仅装插件
  --sync-agents           同步 templates/AGENTS.md 到 ~/.pi/agent/AGENTS.md
  --dry-run               仅打印将执行的命令，不实际安装
  -h, --help              显示帮助
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --profile)      PROFILE="${2:?missing profile name}"; shift 2 ;;
    --skip-pi)      SKIP_PI=1; shift ;;
    --sync-agents)  SYNC_AGENTS=1; shift ;;
    --dry-run)      DRY_RUN=1; shift ;;
    -h|--help)      usage; exit 0 ;;
    *)              echo "[ERR] 未知参数: $1" >&2; usage; exit 1 ;;
  esac
done

run_cmd() {
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[DRY-RUN] $*"
  else
    "$@"
  fi
}

# 1. 基础依赖检查
command -v curl >/dev/null 2>&1 || { echo "[ERR] 需要先安装 curl" >&2; exit 1; }

# 2. 安装 Pi 本体（使用官方安装脚本）
if [[ "$SKIP_PI" -eq 0 ]]; then
  echo "==> 安装/更新 Pi CLI..."
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[DRY-RUN] curl -fsSL https://pi.dev/install.sh | sh"
  else
    curl -fsSL https://pi.dev/install.sh | sh
  fi
fi

# 3. 刷新常见 PATH，确保当前子 Shell 能立刻找到 pi
export PATH="$HOME/.local/bin:$HOME/.pi/bin:/usr/local/bin:$PATH"
if command -v npm >/dev/null 2>&1; then
  NPM_BIN="$(npm prefix -g 2>/dev/null)/bin"
  [[ -d "$NPM_BIN" ]] && export PATH="$NPM_BIN:$PATH"
fi

if [[ "$DRY_RUN" -eq 0 ]] && ! command -v pi >/dev/null 2>&1; then
  echo "[ERR] 未在 PATH 中找到 pi，请先重新打开终端或检查安装路径后再加 --skip-pi 重跑。" >&2
  exit 1
fi

# 4. 拉取对应插件清单并逐个安装
PROFILE_URL="${REPO_RAW_BASE}/profiles/${PROFILE}.txt"
echo "==> 读取插件清单: ${PROFILE} (${PROFILE_URL})"
PKG_LIST="$(curl -fsSL "$PROFILE_URL")"

FAILED_PKGS=()
while IFS= read -r line || [[ -n "$line" ]]; do
  # 去掉注释和首尾空白
  pkg="$(echo "$line" | sed 's/#.*//' | xargs)"
  [[ -z "$pkg" ]] && continue

  echo "==> 安装插件: ${pkg}"
  if ! run_cmd pi install "$pkg"; then
    echo "[WARN] 安装失败，跳过: ${pkg}" >&2
    FAILED_PKGS+=("$pkg")
  fi
done <<< "$PKG_LIST"

# 5. 可选：同步全局 AGENTS.md（自动备份旧文件）
if [[ "$SYNC_AGENTS" -eq 1 ]]; then
  TARGET_DIR="$HOME/.pi/agent"
  TARGET_FILE="${TARGET_DIR}/AGENTS.md"
  echo "==> 同步全局 AGENTS.md -> ${TARGET_FILE}"
  run_cmd mkdir -p "$TARGET_DIR"
  if [[ -f "$TARGET_FILE" && "$DRY_RUN" -eq 0 ]]; then
    BACKUP="${TARGET_FILE}.bak.$(date +%Y%m%d%H%M%S)"
    cp "$TARGET_FILE" "$BACKUP"
    echo "    已备份原文件到: ${BACKUP}"
  fi
  run_cmd curl -fsSL "${REPO_RAW_BASE}/templates/AGENTS.md" -o "$TARGET_FILE"
fi

# 6. 汇总结果
echo ""
echo "========================================"
if [[ ${#FAILED_PKGS[@]} -eq 0 ]]; then
  echo "安装完成！运行 'pi' 启动，使用 '/login' 配置模型，'/subagents-doctor' 检查子 Agent。"
else
  echo "安装完成，但以下插件失败（可稍后手动 pi install）："
  printf '  - %s\n' "${FAILED_PKGS[@]}"
fi
echo "========================================"
