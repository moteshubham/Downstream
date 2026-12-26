# Working on Downstream

Read [README.md](README.md) for the user workflow and [PROJECT_MAP.md](PROJECT_MAP.md) to locate the relevant source and tests. Open the files needed for the task.

## Keep documentation current

For every significant change, review all three documents in the same task. Update each affected file before committing.

- **README.md** owns the app's purpose, user-visible behavior, defaults, requirements and setup.
- **PROJECT_MAP.md** owns architecture, source references, data flow, cross-file dependencies and test coverage.
- **AGENTS.md** owns contributor instructions, verification and release policy.

Keep each fact in one place and link to it elsewhere. Check paths and commands against the repository. Keep version history in [CHANGELOG.md](CHANGELOG.md). Documentation and project instructions alone need no app release.

## Ship every app update

1. Group changes into one release. Prepend a heading like `## 1.4.3 (6)` to CHANGELOG.md followed by user-facing bullets. Increase the build number for each published build. Bump patch for fixes, minor for features or major for breaking changes. Reset lower components to zero.
2. Run `./build.sh` and checks appropriate to the change. Use `./Scripts/test.sh` for the local smoke test with Python 3 and the runtime tools installed. Check affected app flows outside the smoke test's coverage.
3. Check for active downloads and let them finish before closing or replacing the app. Install the built bundle at `/Applications/Downstream.app`. The user authorizes this update and the Git commit and push for each app change.
4. Compare the installed Info.plist values for `CFBundleShortVersionString` and `CFBundleVersion` with the first release heading. Compare the bundled `Contents/Resources/CHANGELOG.md` with the source and run `codesign --verify --strict /Applications/Downstream.app`.
5. Publish via the Git workflow below. Report the installed version, remote commit and any incomplete steps.

## Git workflow

Use Git CLI for commits and pushes. Use the GitHub connector for either action only at the user's explicit request. Before committing or pushing, check status, remotes, branch tracking, commit identity and authentication. If authentication fails, explain the blocker and complete setup before publishing.

Preserve unrelated changes. Stage only relevant files, review the staged diff, commit and push to the tracked GitHub branch. Verify the remote branch SHA against local HEAD.
