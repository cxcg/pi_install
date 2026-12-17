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

configure_powerline_settings() {
  local settings_dir="$HOME/.pi/agent"
  local settings_file="${settings_dir}/settings.json"
  echo "==> 配置 Powerline 缓存显示模式（both）与第二行额度条 (${settings_file})"

  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[DRY-RUN] 合并写入 ${settings_file}: powerline.cache_read.format = \"both\", powerline.layout.secondary += \"custom:quotas\", powerline.customItems += usage-bars"
    return 0
  fi

  mkdir -p "$settings_dir"

  if command -v node >/dev/null 2>&1; then
    node -e '
      const fs = require("fs");
      const file = process.argv[1];
      let data = {};
      if (fs.existsSync(file)) {
        try {
          const raw = fs.readFileSync(file, "utf8").trim();
          if (raw) data = JSON.parse(raw);
        } catch (e) {
          console.error("[WARN] 无法解析现有 settings.json，跳过自动修改:", e.message);
          process.exit(0);
        }
      }
      data.powerline = (data.powerline && typeof data.powerline === "object") ? data.powerline : {};
      data.powerline.cache_read = (data.powerline.cache_read && typeof data.powerline.cache_read === "object") ? data.powerline.cache_read : {};
      data.powerline.cache_read.format = "both";

      data.powerline.layout = (data.powerline.layout && typeof data.powerline.layout === "object") ? data.powerline.layout : {};
      const secondary = Array.isArray(data.powerline.layout.secondary) ? data.powerline.layout.secondary : [];
      if (!secondary.includes("custom:quotas")) secondary.push("custom:quotas");
      data.powerline.layout.secondary = secondary;

      const customItems = Array.isArray(data.powerline.customItems) ? data.powerline.customItems : [];
      const quotaItem = { id: "quotas", statusKey: "usage-bars", position: "secondary" };
      const idx = customItems.findIndex(item => item && typeof item === "object" && item.id === "quotas");
      if (idx >= 0) {
        customItems[idx] = { ...customItems[idx], ...quotaItem };
      } else {
        customItems.push(quotaItem);
      }
      data.powerline.customItems = customItems;

      fs.writeFileSync(file, JSON.stringify(data, null, 2) + "\n", "utf8");
    ' "$settings_file"
  elif command -v python3 >/dev/null 2>&1; then
    python3 - "$settings_file" <<'PY'
import json, os, sys
path = sys.argv[1]
data = {}
if os.path.exists(path):
    try:
        with open(path, "r", encoding="utf-8") as f:
            raw = f.read().strip()
            if raw:
                data = json.loads(raw)
    except Exception as e:
        print(f"[WARN] 无法解析现有 settings.json，跳过自动修改: {e}", file=sys.stderr)
        sys.exit(0)
if not isinstance(data.get("powerline"), dict):
    data["powerline"] = {}
pl = data["powerline"]
if not isinstance(pl.get("cache_read"), dict):
    pl["cache_read"] = {}
pl["cache_read"]["format"] = "both"

if not isinstance(pl.get("layout"), dict):
    pl["layout"] = {}
secondary = pl["layout"].get("secondary")
if not isinstance(secondary, list):
    secondary = []
if "custom:quotas" not in secondary:
    secondary.append("custom:quotas")
pl["layout"]["secondary"] = secondary

custom_items = pl.get("customItems")
if not isinstance(custom_items, list):
    custom_items = []
quota_item = {"id": "quotas", "statusKey": "usage-bars", "position": "secondary"}
for i, item in enumerate(custom_items):
    if isinstance(item, dict) and item.get("id") == "quotas":
        custom_items[i] = {**item, **quota_item}
        break
else:
    custom_items.append(quota_item)
pl["customItems"] = custom_items

with open(path, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
    f.write("\n")
PY
  elif [[ ! -f "$settings_file" ]]; then
    cat > "$settings_file" <<'EOF'
{
  "powerline": {
    "cache_read": {
      "format": "both"
    },
    "layout": {
      "secondary": [
        "custom:quotas"
      ]
    },
    "customItems": [
      {
        "id": "quotas",
        "statusKey": "usage-bars",
        "position": "secondary"
      }
    ]
  }
}
EOF
  else
    echo "[WARN] 未找到 node 或 python3，跳过自动合并 ${settings_file}，请手动配置 powerline.cache_read.format 与 custom:quotas。" >&2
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

# 5. 默认配置 Powerline 缓存命中显示（both）与第二行订阅额度条（usage-bars）
configure_powerline_settings

# 6. 可选：同步全局 AGENTS.md（自动备份旧文件）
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

# 7. 汇总结果
echo ""
echo "========================================"
if [[ ${#FAILED_PKGS[@]} -eq 0 ]]; then
  echo "安装完成！运行 'pi' 启动，使用 '/login' 配置模型，'/subagents-doctor' 检查子 Agent。"
else
  echo "安装完成，但以下插件失败（可稍后手动 pi install）："
  printf '  - %s\n' "${FAILED_PKGS[@]}"
fi
echo "========================================"
