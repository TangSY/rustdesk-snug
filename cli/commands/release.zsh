# rustdesk-snug release：发版。打可分发的包、发到 GitHub 和国内源、给已公开的版本补传国内源。
#
# 约定（照 SpeakMore 的 ship）：
# - 两个下载地址：GitHub Release，和国内源（腾讯云 COS + CDN，国内下载快，官网也从这里取）
# - 发过的版本不改：GitHub 上这个版本已经公开、包又和本机的不一样，就拒绝；国内源同名的包内容不一样也拒绝。要改就升版本号
# - 断了别重打：.rustdesk-snug/dist/<版本>/ 里留着打好的包和它出自哪个提交，ship 重跑时直接用，只补没做完的那一步
use sign app gate cos
autoload -Uz is-at-least

group_usage() {
  cat <<'USAGE'
rustdesk-snug release：发版

  check-tag <标签> 校验标签、VERSION 和当前提交，输出版本号
  dist [<标签>]   Developer ID 签名，App 和 dmg 各自公证、装订票据，再生成应用内更新包；给出标签时也生成 update.json
  ship            本机发版：把关 → check → dist → 写 update.json → 上传并核对 GitHub Release 草稿 →
                  公开并核对下载地址；已配置国内源时一并上传和核对。
                  --prepared 使用 CI 的 macOS 产物，--prepared-with-windows 同时发布 Windows 伴侣包
  mirror <版本>   把 GitHub 上已经公开的版本补传到国内源：rustdesk-snug release mirror 2.0.0

改好 VERSION，将提交合入 main，再推送带说明的同名标签，GitHub Actions 会构建并发版。
USAGE
}

check_release_tag() {
  local tag=$1 version; version="$(read_version)"
  [[ $tag == "v$version" ]] || die "标签应与 VERSION 一致：应为 v$version，收到 $tag"
  local ref="refs/tags/$tag"
  [[ "$(git cat-file -t "$ref" 2>/dev/null)" == tag ]] || die "$tag 必须是 git tag -a 创建的附注标签"
  [[ "$(git rev-parse "$ref^{commit}")" == "$(git rev-parse HEAD)" ]] || die "$tag 指向的不是当前提交"
  [[ -n "$(git for-each-ref --format='%(contents:subject)' "$ref")" ]] || die "$tag 缺少标签说明"
  print -r -- "$version"
}

# 交给苹果公证并等结果。没拿到结论（连不上、超时）隔 30 秒重交，最多 3 次；
# 苹果给了不通过的结论就不重交，把问题清单打出来
notarize() {
  local file=$1 out id="" verdict="" attempt
  local -a profile=(--keychain-profile "$MAC_NOTARY_PROFILE")
  if [[ -n ${MAC_NOTARY_KEYCHAIN:-} ]]; then profile+=(--keychain "$MAC_NOTARY_KEYCHAIN"); fi
  for attempt in 1 2 3; do
    out="$(xcrun notarytool submit "$file" "${profile[@]}" --wait --output-format json || true)"
    id="$(print -r -- "$out" | plutil -extract id raw -o - - 2>/dev/null || true)"
    verdict="$(print -r -- "$out" | plutil -extract status raw -o - - 2>/dev/null || true)"
    [[ -n $id && -n $verdict ]] && break
    (( attempt < 3 )) || die "交给苹果公证 3 次都没拿到结果：${file:t}"
    warn "公证没拿到结果（第 $attempt 次，共 3 次），30 秒后重交"
    sleep 30
  done
  if [[ $verdict == "Accepted" ]]; then
    print -- "公证通过：${file:t}（$id）"
    return 0
  fi
  xcrun notarytool log "$id" "${profile[@]}" >&2 || true
  die "${file:t} 没过公证：$verdict（编号 $id）"
}

require_distribution_setup() {
  (( DEVELOPER_ID )) || die "可分发的包要用 Developer ID Application 证书签名，钥匙串里没有（或 MAC_SIGNING_IDENTITY 指的不是）"
  [[ -n ${MAC_NOTARY_PROFILE:-} ]] || die "没配公证档案。先把 App Store Connect 的 API key 存进钥匙串，再把档案名写进 $MACHINE_ENV：
    xcrun notarytool store-credentials <档案名> --key AuthKey_<Key ID>.p8 --key-id <Key ID> --issuer <Issuer ID>
    echo 'MAC_NOTARY_PROFILE=<档案名>' >> $MACHINE_ENV"
}

# 公证要读钥匙串里的档案；屏幕锁上后档案读不出来，公证中途会失败。打包期间不让机器睡、不让屏幕锁
keep_awake() {
  [[ ${GITHUB_ACTIONS:-} != true ]] || return 0
  caffeinate -d -i -w $$ &
}

# App 装进 dmg：打开后左边是 rustdesk-snug，右边是「应用程序」的替身，拖过去就装好
make_dmg() {
  local dmg=$1 stage; stage="$(mktemp -d)"
  ditto "$APP" "$stage/rustdesk-snug.app"
  ln -s /Applications "$stage/Applications"
  # ULMO（LZMA）比默认的 UDZO 小，macOS 10.15 起都打得开
  hdiutil create -quiet -volname rustdesk-snug -srcfolder "$stage" -format ULMO -ov "$dmg"
  rm -rf "$stage"
}

# 发版工具（Sources/RustDeskSnugRelease）：打更新包、写 update.json
release_tool() { swift run -c release --quiet rustdesk-snug-release "$@"; }

release_files() {
  local name="rustdesk-snug-$1"
  print -rl -- "$name.dmg" "$name.dmg.sha256" "$name.pack" update.json
}

prepare_release_assets() {
  local version=$1 out="$DIST/$1"
  step "update.json"
  release_tool feed "$version" "$out"
  local -a files=("${(@f)$(release_files "$version")}")
  (cd "$out" && shasum -a 256 "${files[@]}" > SHA256SUMS)
}

# 打可分发的包，产物在 .rustdesk-snug/dist/<版本>/：dmg、它的 .sha256、BUILT_FROM（出自哪个提交；工作区有改动时带 -dirty，ship 不会用）
cmd_dist() {
  local tag=${1:-} version
  if [[ -n $tag ]]; then
    version="$(check_release_tag "$tag")"
    [[ -z "$(git status --porcelain)" ]] || die "工作区有没提交的改动：产物会和标签对不上"
  else
    version="$(read_version)"
  fi
  resolve_identity
  require_distribution_setup
  keep_awake
  local out="$DIST/$version" dmg="$DIST/$version/rustdesk-snug-$version.dmg"
  local commit; commit="$(git rev-parse HEAD)"
  [[ -z "$(git status --porcelain)" ]] || { commit="$commit-dirty"; warn "工作区有没提交的改动：这个包只能自己用，ship 不会用它"; }
  rm -rf "$out"
  mkdir -p "$out"

  build_app
  verify_distribution_signature "$APP"
  step "公证 App"
  local zip="$out/rustdesk-snug-$version-notarize.zip"
  ditto -c -k --keepParent "$APP" "$zip"
  notarize "$zip"
  rm -f "$zip"
  xcrun stapler staple -q "$APP"
  xcrun stapler validate -q "$APP"
  spctl --assess --type execute "$APP" || die "Gatekeeper 不认 $APP"

  step "应用内更新包"
  release_tool pack "$APP" "$version" "$out"

  step "打 dmg"
  make_dmg "$dmg"
  sign "$dmg"
  verify_distribution_signature "$dmg"
  step "公证 dmg"
  notarize "$dmg"
  xcrun stapler staple -q "$dmg"
  xcrun stapler validate -q "$dmg"
  # 双击打开 dmg 时系统做的就是这一项检查
  spctl --assess --type open --context context:primary-signature "$dmg" || die "Gatekeeper 不认 $dmg"

  (cd "$out" && shasum -a 256 "${dmg:t}" > "${dmg:t}.sha256")
  print -- "$commit" > "$out/BUILT_FROM"
  if [[ -n $tag ]]; then prepare_release_assets "$version"; fi
  print -- "✅ $dmg（$(describe_identity)，已公证）"
}

# 本地的包能不能直接拿去发：出自 HEAD、工作区当时干净、校验值对得上
dist_is_current() {
  local version=$1 out="$DIST/$1"
  [[ -f $out/BUILT_FROM && -f $out/rustdesk-snug-$version.dmg && -f $out/rustdesk-snug-$version.dmg.sha256 ]] || return 1
  [[ -f $out/rustdesk-snug-$version.pack && -f $out/update-package.json ]] || return 1
  [[ "$(cat "$out/BUILT_FROM")" == "$(git rev-parse HEAD)" ]] || return 1
  (cd "$out" && shasum -a 256 -c -s "rustdesk-snug-$version.dmg.sha256")
}

check_github_account() {
  command -v gh >/dev/null || die "没装 gh（GitHub 命令行）"
  if [[ ${GITHUB_ACTIONS:-} == true ]]; then
    [[ ${GITHUB_REPOSITORY:-} == "$GH_REPO" && -n ${GH_TOKEN:-} ]] || die "请在 $GH_REPO 的发布任务中提供 GH_TOKEN"
    return 0
  fi
  local login; login="$(gh api user --jq .login 2>/dev/null)" || die "gh 没登录（或 GH_CONFIG_DIR 指的配置目录里没有登录）"
  if [[ -n ${GITHUB_ACCOUNT:-} && $login != "$GITHUB_ACCOUNT" ]]; then
    die "gh 现在是 $login，发版要用 $GITHUB_ACCOUNT：在 $MACHINE_ENV 里把 GH_CONFIG_DIR 指向只登录了 $GITHUB_ACCOUNT 的配置目录"
  fi
}

github_release_record() {
  local tag=$1
  gh api --hostname github.com --paginate "repos/$GH_REPO/releases?per_page=100" \
    --jq ".[] | select(.tag_name == \"$tag\") | [(.id | tostring), (if .draft then \"draft\" else \"published\" end)] | @tsv"
}

verify_remote_release_tag() {
  local tag=$1 remote
  remote="$(gh api --hostname github.com "repos/$GH_REPO/git/ref/tags/$tag" --jq .object.sha)" \
    || die "GitHub 上读不到标签 $tag"
  [[ $remote == "$(git rev-parse "refs/tags/$tag")" ]] || die "GitHub 和本机的标签 $tag 不一致"
}

# 草稿中的文件按 GitHub 实际收到的摘要校验。中断时只补传缺项，已上传的不同内容必须先排查。
publish_github_release() {
  local version=$1 release_id=$2 state=$3 tag="v$1" out="$DIST/$1"
  shift 3
  local -a files=("${(@f)$(release_files "$version")}" "$@") missing
  local -A expected uploaded
  local file digest asset_state records line
  for file in "${files[@]}"; do
    digest="$(shasum -a 256 "$out/$file" | cut -d ' ' -f 1)" || die "读取发布产物失败：$out/$file"
    expected[$file]="sha256:$digest"
  done
  if [[ -z $release_id ]]; then
    step "建 GitHub Release 草稿 $tag"
    local notes
    notes="$(git for-each-ref --format='%(contents:subject)%0a%0a%(contents:body)' "refs/tags/$tag")"
    # 新建草稿时，按标签读取的列表和索引可能尚未同步。
    release_id="$(gh api --hostname github.com --method POST "repos/$GH_REPO/releases" \
      -f tag_name="$tag" -f name="rustdesk-snug $version" -f body="$notes" -F draft=true \
      --jq 'select(.draft == true) | .id')" || die "创建 GitHub Release 草稿失败：$tag"
    [[ $release_id =~ '^[0-9]+$' ]] || die "GitHub 创建草稿后未返回有效的 Release ID：$tag"
    state=draft
  fi

  local release_path="repos/$GH_REPO/releases/$release_id"
  local attempted_upload=false
  while true; do
    records="$(gh api --hostname github.com --paginate "$release_path/assets?per_page=100" \
      --jq '.[] | [.name, (.digest // "-"), .state] | @tsv')" || die "读取 $tag 的 GitHub 附件失败"
    uploaded=()
    for line in "${(@f)records}"; do
      [[ -n $line ]] || continue
      IFS=$'\t' read -r file digest asset_state <<< "$line"
      [[ ${expected[$file]-} == "$digest" && $asset_state == uploaded && -z ${uploaded[$file]-} ]] \
        || die "$tag 已有的 GitHub 附件与本次发版产物不一致：$file（$asset_state）"
      uploaded[$file]=1
    done
    missing=()
    for file in "${files[@]}"; do
      [[ -n ${uploaded[$file]-} ]] || missing+=("$out/$file")
    done
    (( ${#missing} )) || break
    [[ $state == draft ]] || die "$tag 已经公开，GitHub 缺少附件，不能重新上传"
    [[ $attempted_upload == false ]] || die "$tag 的 GitHub 草稿在上传后仍缺少附件：${missing[*]}"
    step "补传 $tag 的草稿附件"
    for file in "${missing[@]}"; do
      gh api --hostname github.com --method POST "https://uploads.github.com/$release_path/assets" \
        -f name="${file:t}" -H 'Content-Type: application/octet-stream' --input "$file" --silent \
        || die "上传 $tag 的 GitHub 附件失败：${file:t}"
    done
    attempted_upload=true
  done
  local latest_tag
  latest_tag="$(gh api --hostname github.com graphql \
    -f 'query=query ($owner: String!, $repo: String!) { repository(owner: $owner, name: $repo) { latestRelease { tagName } } }' \
    -f owner="${GH_REPO%%/*}" -f repo="${GH_REPO#*/}" --jq '.data.repository.latestRelease.tagName // empty')" \
    || die "读取 GitHub 最新发布失败"
  if [[ $state == draft ]]; then
    # 构建和重试可能打乱标签顺序。旧版可以公开，固定下载地址仍指向更新的版本。
    local promote=false
    if [[ -z $latest_tag ]] || { [[ $latest_tag =~ '^v[0-9]+\.[0-9]+\.[0-9]+$' ]] &&
                                  ! is-at-least "$version" "${latest_tag#v}"; }; then
      promote=true
      latest_tag=$tag
    fi
    verify_remote_release_tag "$tag"
    step "公开 $tag"
    gh api --hostname github.com --method PATCH "$release_path" \
      -f tag_name="$tag" -F draft=false -f make_latest="$promote" --silent \
      || die "公开 GitHub Release 失败：$tag"
  fi
  if [[ $latest_tag == "$tag" ]]; then
    verify_download "$REPO_URL/releases/latest/download/update.json" "${expected[update.json]#sha256:}"
  fi

  step "从 GitHub 的下载地址核对"
  local base="$REPO_URL/releases/download/$tag" range
  for file in "${files[@]}"; do
    verify_download "$base/$file" "${expected[$file]#sha256:}"
  done
  range="$(curl -fsSL --retry 3 --retry-all-errors --range 0-0 --output /dev/null \
    --write-out '%{http_code}:%{size_download}' "$base/rustdesk-snug-$version.pack")" || die "更新包的字节范围请求失败"
  [[ $range == 206:1 ]] || die "更新包的字节范围请求返回 $range，应为 206:1"
}

cmd_ship() {
  local mode=${1:-}
  [[ -z $mode || $mode == --prepared || $mode == --prepared-with-windows ]] \
    || die "用法：rustdesk-snug release ship [--prepared|--prepared-with-windows]"
  configure_distribution
  local version; version="$(read_version)"
  local tag="v$version" out="$DIST/$version"
  local -a windows_files=()

  step "把关"
  [[ -z "$(git status --porcelain)" ]] || die "工作区有没提交的改动：发出去的会和标签对不上"
  check_release_tag "$tag" >/dev/null
  check_github_account
  if [[ -n $DOWNLOAD_BASE ]]; then require_cos_setup; fi
  verify_remote_release_tag "$tag"

  local record release_id="" state=""
  record="$(github_release_record "$tag")" || die "读取 GitHub Release 状态失败：$tag"
  if [[ -n $record ]]; then
    IFS=$'\t' read -r release_id state <<< "$record"
    [[ $release_id =~ '^[0-9]+$' && ( $state == draft || $state == published ) ]] || die "GitHub 返回了异常的 $tag 发布状态"
  fi

  if [[ -n $mode ]]; then
    dist_is_current "$version" || die "$out 缺少与当前提交一致的安装包或更新包"
    local -a files=("${(@f)$(release_files "$version")}")
    (cd "$out" && shasum -a 256 "${files[@]}" | cmp -s - SHA256SUMS) || die "$out 的发布产物校验未通过"
    if [[ $mode == --prepared-with-windows ]]; then
      local archive=rustdesk-snug-windows-x64.zip
      (cd "$out" && shasum -a 256 "$archive" | cmp -s - "$archive.sha256") \
        || die "$out 的 Windows 伴侣包或 SHA-256 文件校验未通过"
      windows_files=("$archive" "$archive.sha256")
      local driver=rustdesk-snug-iddcx-x64.zip
      if [[ -e "$out/$driver" || -e "$out/$driver.sha256" ]]; then
        (cd "$out" && shasum -a 256 "$driver" | cmp -s - "$driver.sha256") \
          || die "$out 的 Windows 签名驱动包或 SHA-256 文件校验未通过"
        windows_files+=("$driver" "$driver.sha256")
      fi
    fi
    local dmg="$out/rustdesk-snug-$version.dmg"
    verify_distribution_signature "$dmg"
    xcrun stapler validate -q "$dmg"
  elif dist_is_current "$version"; then
    step "$out 里的包出自这个提交，直接用"
    prepare_release_assets "$version"
  else
    [[ $state != "published" ]] || die "$tag 已经公开，本机却没有出自这个提交的包：发过的版本不能改，要改就升版本号"
    run_gate
    cmd_dist "$tag"
  fi
  publish_github_release "$version" "$release_id" "$state" "${windows_files[@]}"

  if [[ -n $DOWNLOAD_BASE ]]; then
    publish_cos "$version" "$out"
    publish_cos_update "$version" "$out"
  fi
  print -- "✅ rustdesk-snug $version 已发布：$REPO_URL/releases/tag/$tag"
}

# 把 GitHub 上已经公开的版本补传到国内源：包从 GitHub 下载、比过校验值再传，两边是同一个文件
cmd_mirror() {
  require_download_base
  local version="${1#v}"
  [[ $version =~ '^[0-9]+\.[0-9]+\.[0-9]+$' ]] || die "用法：rustdesk-snug release mirror <版本>，比如 rustdesk-snug release mirror 2.0.0"
  local tag="v$version" name="rustdesk-snug-$version.dmg"
  check_github_account
  require_cos_setup
  [[ "$(gh release view "$tag" --json isDraft --jq .isDraft 2>/dev/null)" == "false" ]] \
    || die "GitHub 上没有已经公开的 $tag：国内源只补传公开了的版本，新版本用 rustdesk-snug release ship 发"
  local dir; dir="$(mktemp -d)"
  step "从 GitHub 下载 $tag 的安装包"
  gh release download "$tag" --pattern "$name" --pattern "$name.sha256" --dir "$dir"
  (cd "$dir" && shasum -a 256 -c -s "$name.sha256") || die "下载下来的 $name 和 GitHub 上的校验值对不上"
  publish_cos "$version" "$dir"
  # 有应用内更新的版本一并补传，latest/update.json 才会跟着换。grep 不用 -q，理由同 cmd_ship
  if gh release view "$tag" --json assets --jq '.assets[].name' | grep -x update.json >/dev/null; then
    gh release download "$tag" --pattern "rustdesk-snug-$version.pack" --pattern update.json --dir "$dir"
    publish_cos_update "$version" "$dir"
  fi
  rm -rf "$dir"
  print -- "✅ rustdesk-snug $version 已在国内源：$DOWNLOAD_BASE/v$version/$name"
}

group_main() {
  case "${1:-help}" in
    check-tag) check_release_tag "${2:?请给出带说明的版本标签}" ;;
    dist) cmd_dist "${2:-}" ;;
    ship) cmd_ship "${2:-}" ;;
    mirror) cmd_mirror "${2:-}" ;;
    help|-h|--help) group_usage ;;
    *) group_usage >&2; die "不认识的命令：rustdesk-snug release $1" ;;
  esac
}
