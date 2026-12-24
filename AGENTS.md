For each Downstream release, prepend a heading in CHANGELOG.md matching the existing format, followed by user-facing bullet points. The heading supplies the app version and build number. Increase the build number for each published build. Increment the patch for fixes, minor for features, or major for breaking changes, resetting lower components to zero. Group changes shipped together in one release. Verify the installed bundle version and release notes after updating.

Use Git CLI commands for commits and pushes. Before committing or pushing, check repository status, remotes, branch tracking, commit identity and authentication. Keep the user's unrelated changes intact. If authentication is unavailable, explain the blocker and complete the Git setup before publishing. Use the GitHub connector for commits or pushes only if the user explicitly requests it.

For every app update, complete the release workflow in the same task:

1. Update the version, build number and changelog.
2. Build the app and run checks appropriate to the change.
3. Update /Applications/Downstream.app. Check for active downloads before closing or replacing the installed app, and allow active work to finish.
4. Verify the installed version, bundled release notes and code signature.
5. Commit the relevant changes and push to the tracked GitHub branch using Git CLI commands. The user has authorized these commits, pushes and installed app updates as part of future app changes.
6. Verify the remote commit and report the installed version and any incomplete steps.

Project instruction or documentation changes alone do not require an app release.
