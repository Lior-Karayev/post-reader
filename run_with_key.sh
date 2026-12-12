#!/usr/bin/env bash
# Installs Post Reader on a connected Android phone with a Gemini API key,
# then saves a screenshot of the AI answer.
# The key is typed at a hidden prompt and is never written to the source code.
set -euo pipefail
cd "$(dirname "$0")"

APP=com.example.post_reader
APK=build/app/outputs/flutter-apk/app-debug.apk
SHOT=screenshots/04_ai_answer.png

ADB=$(command -v adb || true)
[ -n "$ADB" ] || ADB="$HOME/Android/Sdk/platform-tools/adb"
[ -x "$ADB" ] || { echo "adb was not found."; exit 1; }
"$ADB" get-state >/dev/null 2>&1 || {
  echo "Connect exactly one Android phone with USB debugging on."; exit 1; }

read -rsp "Paste your Gemini API key (it stays hidden), then press Enter: " KEY
echo
[[ "$KEY" =~ ^[A-Za-z0-9._-]+$ ]] || {
  echo "The key is empty or contains unexpected characters."; exit 1; }

# Pass the key through a private temporary file, deleted when the script ends.
DEFINES=$(mktemp)
trap 'rm -f "$DEFINES"' EXIT
printf '{"AI_API_KEY":"%s"}' "$KEY" > "$DEFINES"
unset KEY

flutter build apk --debug --dart-define-from-file="$DEFINES"
rm -f "$DEFINES"

echo "Installing. Unlock the phone and tap Install if it asks."
"$ADB" install -r "$APK"
"$ADB" shell am start -n "$APP/.MainActivity" >/dev/null

echo
echo "On the phone: tap the robot icon, type a question and tap Send."
read -rp "When the answer is on the screen, press Enter here: " _
# Only take the screenshot if Post Reader is the app on the screen.
if "$ADB" shell dumpsys window | grep mCurrentFocus | grep -q "$APP"; then
  mkdir -p screenshots
  "$ADB" exec-out screencap -p > "$SHOT"
  echo "Saved $SHOT"
else
  echo "Post Reader is not on the screen, so no screenshot was taken."
fi

echo
read -rp "Remove the key now (uninstalls the app and runs flutter clean)? [y/N] " A
if [[ "$A" =~ ^[Yy]$ ]]; then
  "$ADB" uninstall "$APP"
  flutter clean
else
  echo "The installed app and the build/ folder still contain your key."
fi
