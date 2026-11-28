#!/usr/bin/env bash
# 一键构建：补图标 → 悬停阴影 → 标定页。
#
#   ./main.sh            只补 web_icon 里还没有的图标，已有图标不重渲染
#   ./main.sh --force    按当前 optical_fit 参数重渲染全部图标
#   ./main.sh --no-lab   跳过标定页变体（web_icon/lab，首次约 2 分钟）
#
# 环境变量
#   PYTHON     指定解释器（默认 python3）
#   DIAMETER   裸标志视觉直径 ÷ 显示圆（默认 0.6，与 optical_fit 一致）

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

PYTHON="${PYTHON:-python3}"
DIAMETER="${DIAMETER:-0.6}"
FORCE=0
WITH_LAB=1

for arg in "$@"; do
    case "$arg" in
        --force) FORCE=1 ;;
        --no-lab) WITH_LAB=0 ;;
        -h|--help) sed -n '2,10p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "未知参数: ${arg}（可用: --force, --no-lab, -h）" >&2; exit 2 ;;
    esac
done

say() { printf '\n== %s\n' "$1"; }

command -v "$PYTHON" >/dev/null 2>&1 || {
    echo "找不到 ${PYTHON}，用 PYTHON=/path/to/python3 ./main.sh 指定解释器" >&2
    exit 1
}

if ! "$PYTHON" - <<'PY'
import numpy, PIL  # noqa: F401
PY
then
    echo '缺少依赖，先执行: python3 -m pip install numpy pillow' >&2
    exit 1
fi

for dir in ori_icon web_icon; do
    [ -d "$dir" ] || { echo "找不到 $dir/，请在项目根目录运行" >&2; exit 1; }
done

ICON_ARGS=(ori_icon -o web_icon --from-index index.html --diameter "$DIAMETER")
if [ "$FORCE" -eq 0 ]; then
    ICON_ARGS+=(--missing)
    say "1/4 补齐缺失图标  web_icon（视觉直径 ${DIAMETER}）"
else
    say "1/4 重渲染全部图标  web_icon（视觉直径 ${DIAMETER}）"
fi
"$PYTHON" tools/optical_fit.py "${ICON_ARGS[@]}"

say '2/4 生成悬停阴影  css/icon-glow.css'
"$PYTHON" tools/gen_icon_glow.py

if [ "$WITH_LAB" -eq 1 ]; then
    say '3/4 生成标定页  index-lab.html'
    "$PYTHON" tools/make_lab_page.py

    say '4/4 生成标定数据与变体  js/lab-data.js · web_icon/lab'
    "$PYTHON" tools/gen_lab.py --fill "$DIAMETER"
else
    say '3/4 跳过标定页（--no-lab）'
    say '4/4 跳过标定变体（--no-lab）'
fi

say '完成'
