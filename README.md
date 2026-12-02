shamiTuner for iOS, built with SwiftUI

## Versioning

The version (`MARKETING_VERSION`, e.g. `1.2.0`) and build number (`CURRENT_PROJECT_VERSION`) are Xcode build settings, shown on the About screen as "Version 1.2.0 (8)". Change them with the bump script rather than by hand so every target stays in sync:

```bash
scripts/bump-version.sh                  # show the current version
scripts/bump-version.sh build            # new build of the same version (e.g. a TestFlight respin)
scripts/bump-version.sh patch|minor|major
scripts/bump-version.sh set 2.0.0
```

Every command also increments the build number, which App Store Connect requires to be unique and increasing. Add `--commit` to commit the change and tag it `v<version>-<build>`; push tags with `git push --follow-tags`.
