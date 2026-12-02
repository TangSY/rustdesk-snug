# 各分组共用：仓库常量、.rustdesk-snug/ 的摆法、输出、本机配置、版本号、下载核对。入口 rustdesk-snug 最先加载它，
# 别的部件用 use 按需加载（cli/lib/<名>.zsh，加载过的不重复加载）

typeset -gr APP_NAME="rustdesk-snug"
typeset -gr BUNDLE_ID="local.rustdesk-snug"
typeset -gr COS_PREFIX="$APP_NAME"
typeset -gr REPO_URL="https://github.com/TangSY/rustdesk-snug"
export GH_REPO="${REPO_URL#https://github.com/}"
typeset -g DOWNLOAD_BASE=""

# CDN 可选。只允许本项目的路径，避免复用上游前缀。
configure_distribution() {
  local base=${RUSTDESK_SNUG_DOWNLOAD_BASE:-}
  [[ -z $base || $base =~ '^https://[A-Za-z0-9.-]+(/[A-Za-z0-9._~-]+)*/rustdesk-snug/?$' ]] \
    || die "RUSTDESK_SNUG_DOWNLOAD_BASE 须填写以 /rustdesk-snug 结尾的 HTTPS 下载地址"
  DOWNLOAD_BASE="${base%/}"
}

require_download_base() {
  configure_distribution
  [[ -n $DOWNLOAD_BASE ]] || die "请在 $MACHINE_ENV 配置 RUSTDESK_SNUG_DOWNLOAD_BASE"
}

# 命令行生成的东西都在 .rustdesk-snug/（整个不进 git）：
#   build/rustdesk-snug.app      测试版（dev app、install），发版的 dist 也在这里组装
#   dist/<版本>/        可分发的安装包（release dist、ship）
#   machine.env         本机配置（样板 cli/machine.env.example）
#   venv/               国内源用的 Python 环境（传文件、拉访问日志），缺了自动装
#   stats/              国内源的 CDN 访问日志缓存和本机出口（ops stats），日志里有用户 IP
#   lab/、android-sdk/  实验台的产物和安卓 SDK（dev lab）
typeset -gr RUSTDESK_SNUG_DIR=.rustdesk-snug
typeset -gr APP=$RUSTDESK_SNUG_DIR/build/$APP_NAME.app
typeset -gr DIST=$RUSTDESK_SNUG_DIR/dist
typeset -gr MACHINE_ENV=$RUSTDESK_SNUG_DIR/machine.env

die() { print -u2 -- "❌ $*"; exit 1; }
warn() { print -u2 -- "⚠️  $*"; }
step() { print -- "==> $*"; }

typeset -gA _rustdesk_snug_loaded
use() {
  local name
  for name; do
    (( ${+_rustdesk_snug_loaded[$name]} )) && continue
    _rustdesk_snug_loaded[$name]=1
    source "$CLI/lib/$name.zsh"
  done
}

# 命令行参数里的相对路径按敲命令时所在的目录算（入口会 cd 到仓库根目录）
caller_path() { [[ $1 == /* ]] && print -r -- "$1" || print -r -- "$CALLER_DIR/$1"; }

# 本机配置：只认 KEY=VALUE 行，开头的 ~ 展开成家目录；环境里已经有的不覆盖
load_machine_env() {
  [[ -f $MACHINE_ENV ]] || return 0
  local key value
  while IFS='=' read -r key value; do
    [[ $key =~ '^[A-Z_][A-Z0-9_]*$' ]] || continue
    value="${value%\"}"; value="${value#\"}"
    [[ $value == "~/"* ]] && value="$HOME/${value#\~/}"
    [[ -n ${(P)key:-} || -z $value ]] || export "$key=$value"
  done < $MACHINE_ENV
}

read_version() {
  local version; version="$(tr -d '[:space:]' < VERSION)"
  [[ $version =~ '^[0-9]+\.[0-9]+\.[0-9]+$' ]] || die "VERSION 里的版本号不合法：「$version」"
  print -- "$version"
}

# 从下载地址拉下来比校验值：GitHub 和国内源都这样核对。
# 网络偶尔断一下（实测本机到 CDN 零星有 SSL 握手失败，curl 35）就重试，最多 3 次
verify_download() {
  local url=$1 want=$2 got
  got="$(curl -fsSL --retry 3 --retry-all-errors --retry-delay 2 "$url" | shasum -a 256 | cut -d ' ' -f 1)" || die "下载不了 $url"
  [[ $got == "$want" ]] || die "$url 上的和本机的不一样（$got ≠ $want）"
  print -- "下载地址核对过：$url"
}
