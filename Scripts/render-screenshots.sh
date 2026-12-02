#!/bin/sh
set -eu

OUTPUT=${1:?usage: Scripts/render-screenshots.sh /absolute/output/directory}
case "$OUTPUT" in
  /*) ;;
  *) echo "error: output directory must be absolute" >&2; exit 1 ;;
esac

MENUREADER_SCREENSHOT_DIR="$OUTPUT" MENUREADER_SCREENSHOT_LANGUAGE=en \
  swift test --filter ScreenshotTests/testRenderReviewScreenshotsOffscreen
MENUREADER_SCREENSHOT_DIR="$OUTPUT" MENUREADER_SCREENSHOT_LANGUAGE=zh-Hans \
  swift test --filter ScreenshotTests/testRenderReviewScreenshotsOffscreen
