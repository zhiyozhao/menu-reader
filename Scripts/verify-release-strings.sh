#!/bin/sh
# Reject personal/build paths and private markers; keep the public bundle ID.
set -eu

BINARY=${1:?usage: verify-release-strings.sh PATH_TO_EXECUTABLE}
[ -f "$BINARY" ] && [ -r "$BINARY" ] || {
    echo "error: release executable is missing or unreadable" >&2
    exit 1
}

PATH_HITS=$(strings -a "$BINARY" | grep -c '/Users/' || true)
BUILD_HITS=$(strings -a "$BINARY" | grep -Eic '/(private/)?tmp/[^ ]*(build|packages|\.bundle)|/var/folders/|(^|[ /])\.build/|DerivedData/|/Build/(Products|Intermediates)|menu-reader-release-' || true)
PUBLIC_ID_HITS=$(strings -a "$BINARY" | grep -c 'com\.zhiyozhao\.menureader' || true)
USER_HITS=$(strings -a "$BINARY" | sed 's/com\.zhiyozhao\.menureader//g' | grep -ci 'zhao' || true)
# BSD strings can omit UTF-8 Chinese, so also scan the raw bytes for company
# and unrelated private-project markers.
COMPANY_HITS=$(LC_ALL=C grep -aEic 'bytedance|byted\.org|feishu|larkoffice|foxmail|字节跳动|飞书' "$BINARY" || true)
PRIVATE_PROJECT_HITS=$(LC_ALL=C grep -aEic 'maclip' "$BINARY" || true)
printf 'release strings check: /Users/=%s build_paths=%s unapproved_zhao=%s company=%s private_project=%s public_namespace=%s\n' \
    "$PATH_HITS" "$BUILD_HITS" "$USER_HITS" "$COMPANY_HITS" "$PRIVATE_PROJECT_HITS" "$PUBLIC_ID_HITS"

if [ "$PATH_HITS" -ne 0 ] || [ "$BUILD_HITS" -ne 0 ] || [ "$USER_HITS" -ne 0 ] || [ "$COMPANY_HITS" -ne 0 ] || [ "$PRIVATE_PROJECT_HITS" -ne 0 ]; then
    echo "error: release executable contains a personal/build path or private marker" >&2
    exit 1
fi
