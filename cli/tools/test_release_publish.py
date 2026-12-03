import hashlib
import subprocess
import tempfile
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
VERSION = "3.9.0"
ASSETS = (
    f"rustdesk-snug-{VERSION}.dmg",
    f"rustdesk-snug-{VERSION}.dmg.sha256",
    f"rustdesk-snug-{VERSION}.pack",
    "update.json",
)
WINDOWS_ASSETS = ("rustdesk-snug-windows-x64.zip", "rustdesk-snug-windows-x64.zip.sha256")
DRIVER_ASSETS = ("rustdesk-snug-iddcx-x64.zip", "rustdesk-snug-iddcx-x64.zip.sha256")
UPLOAD_MISSING = [f"upload:{name}" for name in ASSETS[2:]]
CHECK_LATEST = "download:latest/download/update.json"
CHECK_VERSIONED = [f"download:download/v{VERSION}/{name}" for name in ASSETS]

# 运行实际发版函数，把 GitHub API、下载和上传替换为项目内的本地输入。
PUBLISH = r"""
set -euo pipefail
readonly CLI=$1/cli
source "$CLI/lib/common.zsh"
source "$CLI/commands/release.zsh"
fixture_version=$2 fixture_state=$3 fixture_latest=$4
fixture_release_id=$5 fixture_created_id=$6
readonly fixture_draft_id=${fixture_release_id:-$fixture_created_id}
readonly fixture_tag_sha=1111111111111111111111111111111111111111
readonly fixture_notes=$'测试发布标题\n\n- 第一项\n- 第二项'
shift 6

git() {
  case $1 in
    for-each-ref) print -r -- "$fixture_notes" ;;
    rev-parse)
      [[ $2 == "refs/tags/v$fixture_version" ]] || die "未预期的 Git 引用：$2"
      print -r -- "$fixture_tag_sha"
      ;;
    *) die "未预期的 Git 命令：$1" ;;
  esac
}

gh() {
  case "$1 $2" in
    'api --hostname')
      case $4 in
        graphql) print -r -- "$fixture_latest" ;;
        "repos/$GH_REPO/git/ref/tags/v$fixture_version") print -r -- "$fixture_tag_sha" ;;
        --paginate)
          if [[ $5 == "repos/$GH_REPO/releases?per_page=100" ]]; then
            print -r -- 'list:releases' >> calls
            return 0
          fi
          [[ $5 == "repos/$GH_REPO/releases/$fixture_draft_id/assets?per_page=100" ]] || die "未预期的附件读取：$5"
          local file=assets-before
          [[ ! -e uploaded ]] || file=assets-after
          cat "$file"
          ;;
        --method)
          case "$5 $6" in
            "POST repos/$GH_REPO/releases")
              [[ $8 == "tag_name=v$fixture_version" && ${10} == "name=rustdesk-snug $fixture_version" &&
                 ${12} == "body=$fixture_notes" && ${14} == draft=true ]] || die "创建草稿的参数不一致"
              print -r -- 'create:draft' >> calls
              print -r -- "$fixture_created_id"
              ;;
            "POST https://uploads.github.com/repos/$GH_REPO/releases/$fixture_draft_id/assets")
              local name=${8#name=} file=${12}
              [[ ${file:t} == "$name" && -f $file ]] || die "上传附件的参数不一致"
              print -r -- "upload:$name" >> calls
              touch uploaded
              ;;
            "PATCH repos/$GH_REPO/releases/$fixture_draft_id")
              [[ $8 == "tag_name=v$fixture_version" && ${10} == draft=false ]] || die "公开草稿的参数不一致"
              print -r -- "publish:${12}" >> calls
              ;;
            *) die "未预期的 API：$5 $6" ;;
          esac
          ;;
        *) die "未预期的 API：$4" ;;
      esac
      ;;
    *) die "未预期的 GitHub 命令：$1 $2" ;;
  esac
}

verify_download() { print -r -- "download:${1#"$REPO_URL/releases/"}" >> calls; }
curl() { print -r -- '206:1'; }
publish_github_release "$fixture_version" "$fixture_release_id" "$fixture_state" "$@"
"""


class PublishTest(unittest.TestCase):
    def publish(self, *, before=ASSETS[:2], after=None, extra_after=False, latest="",
                state="draft", extra_assets=(), release_id="50", created_id="73"):
        assets = ASSETS + extra_assets
        if after is None:
            after = assets
        work = ROOT / ".rustdesk-snug"
        work.mkdir(exist_ok=True)
        with tempfile.TemporaryDirectory(prefix="test-release-", dir=work) as scratch:
            scratch = Path(scratch)
            out = scratch / ".rustdesk-snug" / "dist" / VERSION
            out.mkdir(parents=True)
            records = {}
            for name in assets:
                content = name.encode()
                (out / name).write_bytes(content)
                digest = hashlib.sha256(content).hexdigest()
                records[name] = f"{name}\tsha256:{digest}\tuploaded\n"
            (scratch / "assets-before").write_text("".join(records[name] for name in before))
            updated = "".join(records[name] for name in after)
            if extra_after:
                updated += "unexpected.txt\tsha256:0\tuploaded\n"
            (scratch / "assets-after").write_text(updated)
            result = subprocess.run(
                ["/bin/zsh", "-f", "-s", str(ROOT), VERSION, state, latest, release_id, created_id, *extra_assets],
                input=PUBLISH, capture_output=True, text=True, cwd=scratch, timeout=15,
                env={"PATH": "/usr/bin:/bin", "LC_ALL": "en_US.UTF-8"},
            )
            calls = scratch / "calls"
            return result, calls.read_text().splitlines() if calls.exists() else []

    def test_draft_retry_uploads_only_missing_assets(self):
        result, calls = self.publish()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(calls, [*UPLOAD_MISSING, "publish:make_latest=true", CHECK_LATEST, *CHECK_VERSIONED])

    def test_new_draft_can_publish_before_it_appears_in_release_list(self):
        result, calls = self.publish(before=(), state="", release_id="")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(calls, [
            "create:draft", *(f"upload:{name}" for name in ASSETS),
            "publish:make_latest=true", CHECK_LATEST, *CHECK_VERSIONED,
        ])

    def test_invalid_draft_id_stops_before_upload(self):
        result, calls = self.publish(before=(), state="", release_id="", created_id="null")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("未返回有效的 Release ID", result.stderr)
        self.assertEqual(calls, ["create:draft"])

    def test_draft_retry_uploads_and_verifies_windows_assets(self):
        result, calls = self.publish(before=ASSETS, extra_assets=WINDOWS_ASSETS)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(calls, [
            *(f"upload:{name}" for name in WINDOWS_ASSETS), "publish:make_latest=true", CHECK_LATEST,
            *CHECK_VERSIONED, *(f"download:download/v{VERSION}/{name}" for name in WINDOWS_ASSETS),
        ])

    def test_missing_windows_checksum_keeps_draft(self):
        result, calls = self.publish(before=ASSETS, after=ASSETS + WINDOWS_ASSETS[:1], extra_assets=WINDOWS_ASSETS)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(WINDOWS_ASSETS[1], result.stderr)
        self.assertEqual(calls, [f"upload:{name}" for name in WINDOWS_ASSETS])

    def test_signed_driver_assets_travel_with_windows_companion(self):
        windows = WINDOWS_ASSETS + DRIVER_ASSETS
        result, calls = self.publish(before=ASSETS, extra_assets=windows)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(calls, [
            *(f"upload:{name}" for name in windows), "publish:make_latest=true", CHECK_LATEST,
            *CHECK_VERSIONED, *(f"download:download/v{VERSION}/{name}" for name in windows),
        ])

    def test_publish_rejects_an_extra_asset_after_upload(self):
        result, calls = self.publish(extra_after=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("unexpected.txt", result.stderr)
        self.assertEqual(calls, UPLOAD_MISSING)

    def test_upload_success_with_a_missing_asset_keeps_draft(self):
        result, calls = self.publish(after=ASSETS[:-1])
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("仍缺少附件", result.stderr)
        self.assertIn("update.json", result.stderr)
        self.assertEqual(calls, UPLOAD_MISSING)

    def test_older_release_keeps_latest(self):
        result, calls = self.publish(before=ASSETS, latest="v3.10.0")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(calls, ["publish:make_latest=false", *CHECK_VERSIONED])

    def test_published_release_is_only_reverified(self):
        result, calls = self.publish(before=ASSETS, latest=f"v{VERSION}", state="published")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(calls, [CHECK_LATEST, *CHECK_VERSIONED])
