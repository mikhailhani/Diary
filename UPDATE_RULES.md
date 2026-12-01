# Diary app: how to deliver every change

Read this file before building or editing anything in this project.
Repo: https://github.com/mikhailhani/Diary (Flutter app, Android, built on Arch Linux).

## Language
- Talk to me in Egyptian Arabic.
- Never mix Arabic and English inside the same line.
- Put every command and file name in its own code block.

## The one rule
Every build or edit must be delivered as ONE bash script named `diary_update_vN.sh`
(N = previous version + 1). I run it, and the change is applied, tested, built and
installed on my phone. Do not give me diffs, patches, snippets or "replace this part".

Reply with: the script (as a downloadable file if you can, otherwise one code block),
then one line telling me how to run it:

```bash
bash diary_update_vN.sh
```

## Before writing the script
1. Read the current files from the repo (use the link above). If a file you need is not
   visible, ask me for that file. Never guess its content.
2. The repo only shows what I last pushed. The script below pushes after every success,
   so it should be current.

## What the script must contain
1. **Only changed or new files.** Write each one COMPLETE (never partial) using a
   quoted heredoc so nothing gets expanded:
   `cat > 'lib/file.dart' <<'DIARY_EOF'` ... `DIARY_EOF`.
   Do NOT include files that did not change (this saves tokens).
   To delete a file, use an explicit `rm -f` line inside `write_files`.
2. Checks at the start: the project folder exists, `pubspec.yaml` has `name: diary`,
   and a file created by the previous version exists (else tell me which script to run first).
3. Backup before touching anything, outside the repo:
   `tar -czf "../diary-before-vN-DATE.tar.gz" lib test pubspec.yaml pubspec.lock android/app/src/main`
4. `restore()` function: if writing, analyze or tests fail, delete `lib`, `test`,
   `android/app/src/main`, extract the backup (this also restores pubspec files),
   run `flutter pub get --offline`, and print what failed.
5. Steps, printed with numbers, in this order:
   1. Backup
   2. Writing files (inside a subshell with `set -e`)
   3. `flutter analyze --no-fatal-infos --no-fatal-warnings`
   4. `flutter test` (update or add tests whenever behavior changes)
   5. `flutter build apk --debug --target-platform android-arm64`
   6. `adb install -r build/app/outputs/flutter-apk/app-debug.apk`
      (never uninstall the app, so my data stays)
   7. Push to GitHub so the repo is current. If this step fails, do NOT restore the code,
      just tell me:
      `git add -A && git commit -m "update vN: SHORT_SUMMARY" && git push`
6. Whole output goes to `../update-vN-report.txt` through `main 2>&1 | tee "$REPORT"`,
   and the failure messages tell me to send that report.
7. New packages: add them with `flutter pub add NAME` inside `write_files`.
   Do not edit `pubspec.yaml` by hand unless it is a small safe `sed` guarded by `grep -q`.

## Skeleton to follow

```bash
#!/usr/bin/env bash
# Diary update vN: ONE LINE SUMMARY
VERSION=N
PROJECT="$HOME/Learning/Diary/diary"
cd "$PROJECT" || { echo "Project not found: $PROJECT"; exit 1; }
grep -q '^name: diary' pubspec.yaml || { echo "This is not the diary project"; exit 1; }
BACKUP="../diary-before-v${VERSION}-$(date +%F-%H%M%S).tar.gz"
REPORT="../update-v${VERSION}-report.txt"
[ -f PATH_CREATED_BY_PREVIOUS_VERSION ] || { echo "Run diary_update_v$((VERSION-1)).sh before this one"; exit 1; }

restore() {
  echo "Restoring the previous code..."
  rm -rf lib test android/app/src/main
  tar -xzf "$BACKUP" && flutter pub get --offline
  echo "FAILED at: $1 (previous code restored). Send $REPORT"
}

write_files() {
mkdir -p "lib"
cat > 'lib/example.dart' <<'DIARY_EOF'
// full file content here
DIARY_EOF
}

main() {
  echo "[1/7] Backup"
  tar -czf "$BACKUP" lib test pubspec.yaml pubspec.lock android/app/src/main \
    || { echo "FAILED at: backup (nothing changed)"; return 1; }
  echo "[2/7] Writing files"
  ( set -e; write_files )
  [ $? -eq 0 ] || { restore "writing files"; return 1; }
  echo "[3/7] Analyze"
  flutter analyze --no-fatal-infos --no-fatal-warnings || { restore "analyze"; return 1; }
  echo "[4/7] Tests"
  flutter test || { restore "test"; return 1; }
  echo "[5/7] Build"
  flutter build apk --debug --target-platform android-arm64 \
    || { echo "FAILED at: build. Send $REPORT"; return 1; }
  echo "[6/7] Install"
  adb install -r build/app/outputs/flutter-apk/app-debug.apk \
    || { echo "FAILED at: install. Do NOT uninstall the app. Send $REPORT"; return 1; }
  echo "[7/7] Push to GitHub"
  git add -A && git commit -m "update v${VERSION}: SHORT_SUMMARY" && git push \
    || echo "Push failed. The app is installed fine; push manually later."
  echo "SUCCESS: the new app is installed on the phone"
}

main 2>&1 | tee "$REPORT"
```

## Before you send the script, check yourself
- Every file is complete and compiles together with the files you did not include.
- Imports, class names and method names match the real repo files, not memory.
- The version number is the next one and the previous-version check points to a real file.
- Nothing destructive outside `lib`, `test` and `android/app/src/main`.
