# First publication

1. The repository is [Eifellayer/GrowlBack](https://github.com/Eifellayer/GrowlBack). The MIT license, English/German project description, source and mascot are included.
2. Push to `main` or run the workflow manually to verify Lua syntax, simulated emote tests and ZIP packaging. This does not publish a release.
3. The [CurseForge project](https://authors.curseforge.com/#/projects/1902527/files) has been created. Project ID `1902527` and WoW Forever game version `1.60.1` were confirmed in the author UI and are set in the workflow. Do not select an unrelated client or untested game version.
4. Open GitHub Settings → Secrets and variables → Actions. Set the repository secret `CURSEFORGE_API_TOKEN` to an authorized CurseForge upload token (never commit or post the token). The workflow resolves the exact game-version name to its numeric ID via the authenticated CurseForge game versions API. A manual workflow run can verify the lookup without uploading a file. API docs: https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-api
5. After reviewing the tests and package, create and push tag `v1.2.1` matching the TOC version. The workflow tests, packages, creates a regular GitHub release and uploads to CurseForge only if the secret is present and the exact game version is found. Tag pushes are the only publishing trigger. CurseForge may require moderation. Avoid rerunning the publishing job after a successful CurseForge upload, because the API may create a duplicate file.
6. Verify installation from the generated archive in the actual game and test with another player. Emote directly at the character, at another player, and without a target. Only the first case should trigger a reply or be collected as an incoming diagnostic sample. Inspect the log, test in and out of animal form and check cooldowns.

The workflow does not acquire credentials automatically. Do not paste API tokens into chat, repository files, or logs.
