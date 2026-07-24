# GitHub Actions APK Build Setup

This document explains the automated APK build workflow for Agent-Ultron.

## Workflow Overview

The workflow (`.github/workflows/build-apk.yml`) automatically builds APK files whenever:
- Code is pushed to `master` or `main` branches
- A pull request is created/updated targeting `master` or `main`
- A new version tag is created (e.g., `v1.0.0`)
- Manual trigger via workflow_dispatch

## What the Workflow Does

1. **Checks out your code**
2. **Sets up Java 17** (required for Android/Gradle)
3. **Installs Flutter** (version 3.22.x, stable channel)
4. **Gets Flutter dependencies** (`flutter pub get`)
5. **Builds debug APK** (for testing)
6. **Builds release APK** (production-ready)
7. **Uploads both APKs** as artifacts (30-day retention)
8. **Creates GitHub Release** with release APK (when you create a version tag)

## How to Use

### Automatic Builds
Simply push code or create a PR:
```bash
git push origin master
```

The workflow will automatically start. Check the **Actions** tab on GitHub to see the progress.

### Manual Trigger
1. Go to your repository on GitHub
2. Click **Actions** tab
3. Select **Build APK** workflow
4. Click **Run workflow**
5. Select your branch and click **Run workflow**

### Create a Release
Tag your commit with a version:
```bash
git tag v1.0.0
git push origin v1.0.0
```

This will:
- Build the APK
- Create a GitHub Release with the APK attached

## Accessing Built APKs

### From Artifacts
1. Go to **Actions** tab
2. Click on the completed workflow run
3. Scroll down to **Artifacts**
4. Download `debug-apk` or `release-apk`

### From Releases (Tagged Builds)
1. Go to **Releases** section
2. Click on the version tag
3. Download the `app-release.apk` file

## APK Outputs

- **Debug APK**: `build/app/outputs/apk/debug/app-debug.apk`
  - Faster builds, larger file size
  - Good for development/testing
  
- **Release APK**: `build/app/outputs/apk/release/app-release.apk`
  - Optimized, smaller file size
  - Production-ready

## Troubleshooting

### Build Fails
Check the workflow logs:
1. Go to **Actions** tab
2. Click on the failed run
3. Click on **build** job
4. View the logs for error details

Common issues:
- **Flutter version conflicts**: Check `pubspec.yaml` SDK version requirements
- **Dependency errors**: Try running `flutter clean` and `flutter pub get` locally
- **Gradle errors**: Check `android/build.gradle` and `android/app/build.gradle`

### Long Build Times
First builds take longer (~15-20 minutes) due to:
- Flutter cache download
- Gradle dependency resolution
- Compilation

Subsequent builds are faster due to caching.

## Next Steps (Optional)

### Signing Release APK
To sign your release APK automatically, add signing keys to GitHub Secrets:
1. Generate keystore locally
2. Encode as base64: `base64 -i keystore.jks`
3. Add to GitHub Secrets as `ANDROID_KEYSTORE_FILE`
4. Add keystore password as `ANDROID_KEYSTORE_PASSWORD`
5. Add key alias as `ANDROID_KEY_ALIAS`
6. Update workflow to use signing config

### Split APKs by Architecture
To reduce APK size, build separate APKs for each architecture:
```yaml
- name: Build split APKs
  run: flutter build apk --split-per-abi --release
```

### Upload to Play Store
Add Google Play upload step using `r0adkll/upload-google-play` action.

## References

- [Flutter Build APK Documentation](https://flutter.dev/docs/deployment/android)
- [GitHub Actions Documentation](https://docs.github.com/en/actions)
- [Setup Flutter Action](https://github.com/subosito/flutter-action)
