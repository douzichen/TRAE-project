#!/bin/sh
# R-007（warn）：项目侧术语表 docs/TERMS.md 若存在，必须符合六列口径表格式
# 背景：rules/04:55 已强制"以统一词表为准、同义不同名一律打回"，但库内长期无任何词表产物（ADR-045）。
#       本规则只校验"有表就必须合规"，不强制每个项目都建表——强制建表会与上下文预算及 ADR-011 冲突。
# 判定：找到 <repo>/docs/TERMS.md 即调 scripts/terms_check.sh；无表则通过并说明
# 用法：sh R-007-terms.sh [--root <dir>] ｜ --self-test
set -u

HERE=$(cd "$(dirname "$0")" && pwd)
ENGINE="$HERE/../terms_check.sh"

case "${1:-}" in
  --self-test)
    st=0
    [ -f "$ENGINE" ] || { echo "[R-007] 缺引擎 $ENGINE"; exit 2; }
    sh "$ENGINE" --self-test >/dev/null 2>&1 && echo "[R-007] 自测通过（引擎正反例）" || { echo "[R-007] 自测失败：引擎正反例"; st=1; }
    td=$(cd "$HERE/../.." && pwd)/.git/r007_test.$$
    mkdir -p "$td/docs" 2>/dev/null || { echo "[R-007] 无法建自测目录"; exit 2; }
    cp "$(cd "$HERE/../.." && pwd)/templates/TERMS.template.md" "$td/docs/TERMS.md"
    sh "$0" --root "$td" >/dev/null 2>&1 && echo "[R-007] 正例通过（合规表）" || { echo "[R-007] 正例失败"; st=1; }
    printf '# 坏表\n\n```terms\n术语|口语\nA|B\n```\n\n## 待确认清单\n## 冲突清单\n## 变更记录\n' > "$td/docs/TERMS.md"
    sh "$0" --root "$td" >/dev/null 2>&1 && { echo "[R-007] 反例未拦（缺列）"; st=1; } || echo "[R-007] 反例已拦（缺列）"
    rm -rf "$td" 2>/dev/null || true
    exit "$st"
    ;;
  --root)
    ROOT="${2:-.}"
    ;;
  *) ROOT="." ;;
esac

[ -f "$ENGINE" ] || { echo "[R-007] 缺引擎 $ENGINE"; exit 2; }

found=0
for f in "$ROOT/docs/TERMS.md" "$ROOT"/*/docs/TERMS.md; do
  [ -f "$f" ] || continue
  found=1
  if ! sh "$ENGINE" --registry "$f"; then
    echo "[R-007] 术语表不合规：$f"
    exit 1
  fi
done

# 模板本身也要合规（防止模板腐化后复制污染所有项目）
TPL="$ROOT/templates/TERMS.template.md"
if [ -f "$TPL" ]; then
  sh "$ENGINE" --registry "$TPL" >/dev/null 2>&1 || { echo "[R-007] 模板不合规：$TPL"; exit 1; }
fi

[ "$found" -eq 0 ] && echo "[R-007] 本仓未建 docs/TERMS.md（允许；建了就必须合规）"
exit 0
