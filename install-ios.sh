#!/bin/sh
# dsh-purge iOS 版安装脚本 —— 适用于 Fish Pocket 内置终端
#
# 用法：
#   sh install-ios.sh                     # 自动找 profile，用同目录的 tgz
#   sh install-ios.sh /path/to/pkg.tgz    # 指定 tgz
#   sh install-ios.sh -p web xxx.tgz      # 指定 profile 名
#
# 做的事：把 tgz 解开到 <profile>/node_modules/dsh-purge，
# 备份并改写 <profile>/package.json，让 bundles 里出现 dsh-purge。
# 不需要 npm 账号，不需要联网。

set -eu

TGZ=""
PROFILE_NAME=""

while [ $# -gt 0 ]; do
  case "$1" in
    -p|--profile) PROFILE_NAME="$2"; shift 2 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) TGZ="$1"; shift ;;
  esac
done

SELF_DIR=$(cd "$(dirname "$0")" && pwd)
[ -n "$TGZ" ] || TGZ="$SELF_DIR/dsh-purge-1.1.71-ios.1.tgz"
[ -f "$TGZ" ] || TGZ="$SELF_DIR/dist/dsh-purge-1.1.71-ios.1.tgz"
[ -f "$TGZ" ] || { echo "找不到 tgz：$TGZ"; exit 1; }

# ---------- 1. 定位 DSH_HOME ----------
if [ -n "${DSH_HOME:-}" ] && [ -d "$DSH_HOME/profiles" ]; then
  HOMEDIR="$DSH_HOME"
else
  HOMEDIR=""
  for cand in "$HOME/.dsh" "$HOME/Documents/.dsh" "$(pwd)/.dsh"; do
    [ -d "$cand/profiles" ] && { HOMEDIR="$cand"; break; }
  done
fi
[ -n "$HOMEDIR" ] || { echo "找不到 DSH_HOME（含 profiles 的目录）。请先 export DSH_HOME=<路径> 再跑。"; exit 1; }
echo "DSH_HOME = $HOMEDIR"

# ---------- 2. 选 profile ----------
PROFILE_DIR=""
if [ -n "$PROFILE_NAME" ]; then
  PROFILE_DIR="$HOMEDIR/profiles/$PROFILE_NAME"
  [ -d "$PROFILE_DIR" ] || { echo "没有这个 profile：$PROFILE_DIR"; ls "$HOMEDIR/profiles"; exit 1; }
else
  # 优先 web，其次最近改过的那个
  for name in web desktop; do
    [ -f "$HOMEDIR/profiles/$name/package.json" ] && PROFILE_DIR="$HOMEDIR/profiles/$name" && break
  done
  if [ -z "$PROFILE_DIR" ]; then
    PROFILE_DIR=$(ls -dt "$HOMEDIR"/profiles/*/ 2>/dev/null | while read -r d; do
      [ -f "$d/package.json" ] && echo "$d" && break
    done)
  fi
fi
[ -n "$PROFILE_DIR" ] || { echo "没找到可用 profile。"; ls "$HOMEDIR/profiles"; exit 1; }
echo "profile  = $PROFILE_DIR"

# ---------- 3. 解包到 node_modules ----------
TMP=$(mktemp -d 2>/dev/null || echo "/tmp/dshp-$$")
mkdir -p "$TMP"
tar -xzf "$TGZ" -C "$TMP"
SRC="$TMP/package"
[ -d "$SRC" ] || { echo "tgz 里没有 package/ 目录"; exit 1; }

DEST="$PROFILE_DIR/node_modules/dsh-purge"
mkdir -p "$PROFILE_DIR/node_modules"
rm -rf "$DEST"
cp -R "$SRC" "$DEST"
cp "$TGZ" "$PROFILE_DIR/vendor/" 2>/dev/null || { mkdir -p "$PROFILE_DIR/vendor"; cp "$TGZ" "$PROFILE_DIR/vendor/"; }
rm -rf "$TMP"
echo "解包到   $DEST"

# ---------- 4. 改 package.json ----------
node - "$PROFILE_DIR/package.json" <<'NODE'
const fs = require("node:fs");
const file = process.argv[2];
const raw = fs.readFileSync(file, "utf8");
const bak = file + ".bak-ios-" + Date.now();
fs.writeFileSync(bak, raw);
const pkg = JSON.parse(raw);
pkg.dependencies = pkg.dependencies || {};
pkg.dependencies["dsh-purge"] = "file:vendor/dsh-purge-1.1.71-ios.1.tgz";
pkg.dsh = pkg.dsh || {};
pkg.dsh.profile = pkg.dsh.profile || {};
const bundles = Array.isArray(pkg.dsh.profile.bundles) ? pkg.dsh.profile.bundles : [];
if (!bundles.includes("dsh-purge")) bundles.unshift("dsh-purge");
pkg.dsh.profile.bundles = bundles;
fs.writeFileSync(file, JSON.stringify(pkg, null, 2) + "\n");
console.log("backup   " + bak);
console.log("bundles  " + bundles.join(", "));
NODE

echo ""
echo "装好了。回到 Fish Pocket："
echo "  1) 从多任务里上滑关掉 App，再打开（cordis 重新组合 profile）"
echo "  2) 设置 → 打开官方 Web UI，可以在那里看 dsh-purge 的面板"
echo "  3) 改设置后不需要重启宿主（iOS 没有这个按钮），下拉刷新会话即可"
echo ""
echo "卸载：把上面打印的 package.json 备份还原，并删掉 $DEST"
