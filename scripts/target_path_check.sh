#!/bin/sh
# 路径真源校验器（ADR-044）——通用版：路径登记表属于「项目」，不属于规则库
# 用法：
#   sh scripts/target_path_check.sh [--registry <表>] --validate        校验登记表本身
#   sh scripts/target_path_check.sh [--registry <表>] --list            列出所有 key 与状态
#   sh scripts/target_path_check.sh [--registry <表>] --resolve <key>   解析 key；pending/deny/未知 → 退出码 2
#   sh scripts/target_path_check.sh [--registry <表>] --check <path>    判断路径是否落在可写 key 之下；未知 → 退出码 2
#   sh scripts/target_path_check.sh --self-test                         夹具自测（不依赖仓库内 docs/PATHS.md）
#
# --registry 省略时按顺序自动发现：$PWD/docs/PATHS.md → 规则库仓 docs/PATHS.md
# 设计要点：fail-closed。任何"没把握"的情况都返回非 0，并提示"停下来问用户"。
set -u

ROOT=$(cd "$(dirname "$0")/.." && pwd)
GITDIR=$(git rev-parse --git-dir 2>/dev/null || echo .)
case "$GITDIR" in /*|[A-Za-z]:*) ;; *) GITDIR="$ROOT/$GITDIR" ;; esac
mkdir -p "$GITDIR" 2>/dev/null || true

REG=""
if [ "${1:-}" = "--registry" ]; then
  REG="${2:-}"
  [ -n "$REG" ] || { echo "[PATHS] --registry needs a file path"; exit 1; }
  shift 2
fi
if [ -z "$REG" ]; then
  if [ -f "$PWD/docs/PATHS.md" ]; then
    REG="$PWD/docs/PATHS.md"
  elif [ -f "$ROOT/docs/PATHS.md" ]; then
    REG="$ROOT/docs/PATHS.md"
  fi
fi
CMD="${1:---validate}"
# 自测自带夹具，不要求仓库内已有 docs/PATHS.md
if [ "$CMD" != "--self-test" ]; then
  [ -n "$REG" ] && [ -f "$REG" ] || { echo "[PATHS] registry not found (use --registry <file>)"; exit 3; }
  echo "[PATHS] registry=$REG" >&2
fi

# 抽出 ```paths 围栏内的数据行
rows() {
  awk '/^```paths/{f=1;next} /^```/{if(f){f=0}} f&&/^[^#]/&&NF{print}' "$REG"
}

# 归一化：反斜杠→正斜杠、盘符小写、去尾斜杠、压缩重复斜杠
norm() {
  # 不用 GNU sed 的 \L\E：Git Bash 虽可用，但 ADR-012 要求脚本可移植
  printf '%s' "$1" | tr '\\' '/' | sed -e 's#//*#/#g' -e 's#/$##' \
  | awk '{ if ($0 ~ /^[A-Za-z]:$/) { print "/" tolower(substr($0,1,1)); next }
            if (match($0,/^[A-Za-z]:\//)) print "/" tolower(substr($0,1,1)) "/" substr($0,4); else print }'
}

usage() { sed -n '2,11p' "$0"; exit 1; }

case "$CMD" in
  --list)
    printf '%-8s %-8s %s\n' "KEY" "STATUS" "PATH"
    rows | while IFS='|' read -r k st p rest; do
      printf '%-8s %-8s %s\n' "$k" "$st" "$p"
    done
    exit 0
    ;;

  --resolve)
    KEY="${2:-}"
    [ -n "$KEY" ] || { echo "[PATHS] missing key"; exit 1; }
    LINE=$(rows | awk -F'|' -v k="$KEY" '$1==k{print;exit}')
    if [ -z "$LINE" ]; then
      echo "[PATHS] UNKNOWN_KEY: $KEY"
      echo "[PATHS] stop: 该落点未登记，禁止自拟路径；请先问用户要写到哪个已登记 key（--list 可看候选）"
      exit 2
    fi
    ST=$(printf '%s' "$LINE" | cut -d'|' -f2)
    P=$(printf '%s' "$LINE" | cut -d'|' -f3)
    if [ "$ST" != "ready" ]; then
      echo "[PATHS] NOT_WRITABLE: $KEY (status=$ST)"
      case "$ST" in
        pending) echo "[PATHS] stop: 该落点尚未确认，禁止写入；请向用户补全全路径后再落盘" ;;
        deny)    echo "[PATHS] stop: 该落点状态为 deny（明确禁止），不要请求补全；改用已 ready 的落点或停下" ;;
        *)       echo "[PATHS] stop: 状态不可写，禁止写入" ;;
      esac
      exit 2
    fi
    printf '%s\n' "$P"
    exit 0
    ;;

  --check)
    TARGET="${2:-}"
    [ -n "$TARGET" ] || { echo "[PATHS] missing path"; exit 1; }
    case "$TARGET" in
      //*|\\\\*) echo "[PATHS] REJECT: UNC 路径不支持（归一后与本地路径无法区分）"; exit 2 ;;
    esac
    case "$TARGET" in
      /*|[A-Za-z]:[\\/]*) : ;;
      *) echo "[PATHS] REJECT: 必须是绝对路径（收到: $TARGET）"; exit 2 ;;
    esac
    case "$TARGET" in
      *..*)
        # 只拒绝以 ".." 为独立路径段的情况（"E:\...\x" 里的省略号是合法占位）
        if printf '%s' "$TARGET" | tr '\\' '/' | awk -F/ '{for(i=1;i<=NF;i++) if($i=="..") exit 1}'; then :; else
          echo "[PATHS] REJECT: 路径含 '..' 段，禁止"; exit 2
        fi ;;
    esac
    TN=$(norm "$TARGET")
    # 取名下所有匹配项，按"路径更长者优先"（最具体优先）；最具体项若不可写则拒绝
    CANDS=$(rows | while IFS='|' read -r k st p rest; do
      PN=$(norm "$p")
      case "$TN" in
        "$PN"|"$PN"/*) printf '%s|%s|%s\n' "${#PN}" "$k" "$st" ;;
      esac
    done | sort -rn)
    if [ -z "$CANDS" ]; then
      echo "[PATHS] REJECT: $TARGET 不在任何已登记落点之下"
      echo "[PATHS] stop: 禁止在此写入；要么改用已登记 key，要么先问用户登记（P-094）"
      exit 2
    fi
    # 并列最长 = 歧义，fail-closed（避免排序不稳定导致结果翻转）
    TOPLEN=$(printf '%s\n' "$CANDS" | head -1 | cut -d'|' -f1)
    TIED=$(printf '%s\n' "$CANDS" | awk -F'|' -v L="$TOPLEN" '$1==L' | wc -l | tr -d ' ')
    if [ "$TIED" -gt 1 ]; then
      echo "[PATHS] REJECT: 命中长度并列的多个落点，判定歧义（fail-closed）"; exit 2
    fi
    BEST=$(printf '%s\n' "$CANDS" | head -1)
    BEST_ST=$(printf '%s' "$BEST" | cut -d'|' -f3)
    BEST_K=$(printf '%s' "$BEST" | cut -d'|' -f2)
    if [ "$BEST_ST" != "ready" ]; then
      echo "[PATHS] REJECT: $TARGET 命中最具体落点 key=$BEST_K，但其状态为 $BEST_ST"
      case "$BEST_ST" in
        pending) echo "[PATHS] stop: 该落点尚未确认，请先问用户补全后再写（P-094）" ;;
        deny)    echo "[PATHS] stop: 该落点状态为 deny（明确禁止），不要请求补全；改用已 ready 的落点或停下" ;;
        *)       echo "[PATHS] stop: 状态不可写，禁止写入" ;;
      esac
      exit 2
    fi
    echo "[PATHS] OK: 命中 key=$BEST_K"
    exit 0
    ;;

  --validate)
    BAD="$GITDIR/paths_bad.$$"
    # fail-closed：先建空文件；不可写就中止，避免"写不进去 → 判定为合规"的假绿
    : > "$BAD" 2>/dev/null || { echo "[PATHS] 无法写临时文件（$BAD），fail-closed 中止"; exit 4; }
    rc=0
    SEEN=""
    SEENP=""
    rows | while IFS='|' read -r k st p purpose perm owner extra; do
      if [ -n "${extra:-}" ]; then
        echo "[PATHS] BAD_FIELDS(列数>6): $k|$st|$p|${purpose:-}|${perm:-}|${owner:-}|$extra"; echo X >> "$BAD"; continue
      fi
      if [ -z "${owner:-}" ]; then
        echo "[PATHS] BAD_FIELDS(列数不足 6 或末列为空): $k|$st|$p|${purpose:-}|${perm:-}|"; echo X >> "$BAD"; continue
      fi
      # key 里的 '|' 已由上面的列数校验覆盖，此处不重复匹配
      case "$k" in ''|*' '*) echo "[PATHS] BAD_KEY: '$k'"; echo X >> "$BAD"; continue;; esac
      case "$st" in ready|pending|deny) : ;; *) echo "[PATHS] BAD_STATUS: $k=$st"; echo X >> "$BAD" ;; esac
      case "$p" in
        //*|\\\\*) echo "[PATHS] BAD_PATH(UNC 不支持): $k -> $p"; echo X >> "$BAD"; continue ;;
      esac
      case "$p" in
        /*|[A-Za-z]:[\\/]*) : ;;
        *) echo "[PATHS] BAD_PATH(not absolute): $k -> $p"; echo X >> "$BAD" ;;
      esac
      if printf '%s' "$p" | tr '\\' '/' | awk -F/ '{for(i=1;i<=NF;i++) if($i=="..") exit 1}'; then :; else
        echo "[PATHS] BAD_PATH(contains '..' segment): $k"; echo X >> "$BAD"
      fi
      case "$SEEN" in *"|$k|"*) echo "[PATHS] DUP_KEY: $k"; echo X >> "$BAD" ;; esac
      SEEN="$SEEN|$k|"
      PNV=$(norm "$p")
      case "$SEENP" in *"|$PNV|"*) echo "[PATHS] DUP_PATH: $k 与已登记落点归一后同路径 -> $PNV"; echo X >> "$BAD" ;; esac
      SEENP="$SEENP|$PNV|"
    done
    # 预建的是空文件，故用 -s（非空）判定；用 -f 会永远为真
    if [ -s "$BAD" ]; then rc=4; fi
    rm -f "$BAD"
    if [ "$rc" -eq 0 ]; then
      echo "[PATHS] registry OK（$(rows | wc -l | tr -d ' ') 条）"
    else
      echo "[PATHS] registry INVALID"
    fi
    exit "$rc"
    ;;

  --self-test)
    # 夹具全部落在 .git 下，不读仓库内 docs/PATHS.md；跑完清理但不依赖清理成功（P-053）
    d="$GITDIR/tp_selftest.$$"
    mkdir -p "$d" 2>/dev/null || { echo "[PATHS] 无法创建自测目录 $d"; exit 2; }
    trap 'rm -rf "$d" >/dev/null 2>&1 || true' EXIT
    cat > "$d/good.md" <<'PATHS_FIX'
# 自测夹具（正例）
```paths
# key|状态|路径|用途|写入权限|归属
outer|ready|/data/proj|外层可写|可写|fixture
inner|pending|/data/proj/sub|内层最具体但未确认|待定|fixture
gone|deny|/data/deny|明确禁止|禁写|fixture
```
PATHS_FIX
    cat > "$d/bad.md" <<'PATHS_FIX'
# 自测夹具（反例：重复路径＋非法状态）
```paths
outer|ready|/data/proj|外层|可写|fixture
dup|ready|/data//proj/|与 outer 归一后同路径|可写|fixture
bad|unknown|/data/bad|状态非法|可写|fixture
```
PATHS_FIX
    st=0
    t() { # t <期望rc> <说明> <参数...>
      want=$1; desc=$2; shift 2
      out=$(sh "$0" "$@" 2>&1); got=$?
      if [ "$got" -eq "$want" ]; then
        printf '[PATHS] 用例通过（rc=%s）：%s\n' "$got" "$desc"
      else
        printf '[PATHS] 用例失败（期望 %s 实得 %s）：%s\n' "$want" "$got" "$desc"
        printf '%s\n' "$out"
        st=1
      fi
    }
    t 0 "登记表合法" --registry "$d/good.md" --validate
    t 4 "登记表非法：重复路径＋非法状态" --registry "$d/bad.md" --validate
    t 0 "列目录" --registry "$d/good.md" --list
    t 0 "解析 ready 落点" --registry "$d/good.md" --resolve outer
    t 2 "解析 pending 落点（拒写）" --registry "$d/good.md" --resolve inner
    t 2 "解析 deny 落点（拒写）" --registry "$d/good.md" --resolve gone
    t 2 "解析未知 key" --registry "$d/good.md" --resolve nope
    t 0 "路径落在 ready 之下" --registry "$d/good.md" --check /data/proj/a.md
    t 2 "最具体落点为 pending（外层 ready 不得兜底）" --registry "$d/good.md" --check /data/proj/sub/a.md
    t 2 "路径不在任何落点之下" --registry "$d/good.md" --check /data/other/a.md
    t 2 "相对路径" --registry "$d/good.md" --check a/b.md
    t 2 "含 .. 段" --registry "$d/good.md" --check /data/proj/../etc/x.md
    t 2 "UNC 路径" --registry "$d/good.md" --check '//srv/share/x'
    t 3 "登记表缺失" --registry "$d/none.md" --validate
    if [ "$st" -eq 0 ]; then echo "[PATHS] 自测全部通过（14 例）"; else echo "[PATHS] 自测存在失败"; fi
    exit "$st"
    ;;

  *) usage ;;
esac
