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
UPLOAD_MISSING = f"upload:{ASSETS[2]} {ASSETS[3]}"
CHECK_LATEST = "download:latest/download/update.json"
CHECK_VERSIONED = [f"download:download/v{VERSION}/{name}" for name in ASSETS]

# 运行实际发版函数，把 GitHub API、下载和上传替换为项目内的本地输入。
PUBLISH = r"""
set -euo pipefail
readonly CLI=$1/cli
source "$CLI/lib/common.zsh"
source "$CLI/commands/release.zsh"
fixture_version=$2 fixture_state=$3 fixture_latest=$4

gh() {
  case "$1 $2" in
    'api --hostname')
      case $4 in
        graphql) print -r -- "$fixture_latest" ;;
        --paginate)
          [[ $5 == "repos/$GH_REPO/releases/50/assets?per_page=100" ]] || die "未预期的附件读取：$5"
          local file=assets-before
          [[ ! -e uploaded ]] || file=assets-after
          if [[ $7 == *'select(.state == "uploaded")'* ]]; then
            cut -f1,2 "$file"
          else
            cat "$file"
          fi
          ;;
        *) die "未预期的 API：$4" ;;
      esac
      ;;
    'release upload')
      shift 3
      print -r -- "upload:${(j: :)${@##*/}}" >> calls
      touch uploaded
      ;;
    'release edit') print -r -- "edit:${@: -1}" >> calls ;;
    *) die "未预期的 GitHub 命令：$1 $2" ;;
  esac
}

verify_download() { print -r -- "download:${1#"$REPO_URL/releases/"}" >> calls; }
curl() { print -r -- '206:1'; }
publish_github_release "$fixture_version" 50 "$fixture_state"
"""


class PublishTest(unittest.TestCase):
    def publish(self, *, before=ASSETS[:2], after=ASSETS, extra_after=False, latest="", state="draft"):
        work = ROOT / ".rustdesk-snug"
        work.mkdir(exist_ok=True)
        with tempfile.TemporaryDirectory(prefix="test-release-", dir=work) as scratch:
            scratch = Path(scratch)
            out = scratch / ".rustdesk-snug" / "dist" / VERSION
            out.mkdir(parents=True)
            records = {}
            for name in ASSETS:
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
                ["/bin/zsh", "-f", "-s", str(ROOT), VERSION, state, latest],
                input=PUBLISH, capture_output=True, text=True, cwd=scratch, timeout=15,
                env={"PATH": "/usr/bin:/bin", "LC_ALL": "en_US.UTF-8"},
            )
            calls = scratch / "calls"
            return result, calls.read_text().splitlines() if calls.exists() else []

    def test_draft_retry_uploads_only_missing_assets(self):
        result, calls = self.publish()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(calls, [UPLOAD_MISSING, "edit:--latest=true", CHECK_LATEST, *CHECK_VERSIONED])

    def test_publish_rejects_an_extra_asset_after_upload(self):
        result, calls = self.publish(extra_after=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("unexpected.txt", result.stderr)
        self.assertEqual(calls, [UPLOAD_MISSING])

    def test_upload_success_with_a_missing_asset_keeps_draft(self):
        result, calls = self.publish(after=ASSETS[:-1])
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("仍缺少附件", result.stderr)
        self.assertIn("update.json", result.stderr)
        self.assertEqual(calls, [UPLOAD_MISSING])

    def test_older_release_keeps_latest(self):
        result, calls = self.publish(before=ASSETS, latest="v3.10.0")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(calls, ["edit:--latest=false", *CHECK_VERSIONED])

    def test_published_release_is_only_reverified(self):
        result, calls = self.publish(before=ASSETS, latest=f"v{VERSION}", state="published")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(calls, [CHECK_LATEST, *CHECK_VERSIONED])
