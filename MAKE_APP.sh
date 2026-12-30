#!/bin/bash
# Builds the XP12 app on GitHub and downloads it. Run: bash MAKE_APP.sh
cd "$(dirname "$0")" || exit 1
stop() { echo; echo "STOPPED: $1"; echo "Send this whole window to Claude."; exit 1; }
[ -f .github/workflows/xp12.yml ] || stop "project folder is incomplete"
command -v gh >/dev/null || brew install gh || stop "could not install gh"
if ! gh auth status -h github.com >/dev/null 2>&1; then
  echo "Sign in: copy the code shown, press Return, paste it in the browser."
  gh auth login -h github.com -p https -w -s workflow || stop "sign in failed, run this again"
fi
gh auth setup-git -h github.com || stop "git setup failed"
USER_NAME=$(gh api user -q .login) || stop "cannot read your GitHub account"
USER_ID=$(gh api user -q .id) || stop "cannot read your GitHub account"
[ -d .git ] || git init -q -b main || stop "git init failed"
git config user.name "$USER_NAME"
git config user.email "$USER_ID+$USER_NAME@users.noreply.github.com"
git add -A
git diff --cached --quiet || git commit -qm "XP12 version" || stop "commit failed"
REPO="$USER_NAME/OpenDuckFrame-XP12"
gh repo view "$REPO" >/dev/null 2>&1 || gh repo create "$REPO" --public || stop "could not create repository"
git remote get-url origin >/dev/null 2>&1 || git remote add origin "https://github.com/$REPO.git"
git push -u origin main || stop "upload failed"
sleep 10
gh workflow run xp12.yml -R "$REPO" || stop "could not start the build"
sleep 15
RUN=$(gh run list -R "$REPO" -w xp12.yml -L 1 --json databaseId -q '.[0].databaseId')
[ -n "$RUN" ] || stop "build not found"
echo "Building. This can take a long time. Keep this window open."
if ! gh run watch "$RUN" -R "$REPO" --exit-status; then
  gh run view "$RUN" -R "$REPO" --log-failed | tail -40
  stop "the build failed"
fi
OUT=$(mktemp -d "$HOME/Downloads/XP12-app.XXXXXX")
gh run download "$RUN" -R "$REPO" -n OpenDuckFrame-XP12-app -D "$OUT" || stop "download failed"
ditto -x -k "$OUT/OpenDuckFrame-XP12-app.zip" "$OUT" || stop "unzip failed"
open "$OUT"
echo "DONE. Drag OpenDuckFrame to Applications."
