# Changelog

All notable changes to this project will be documented in this file.

## Attributors

- Bert Berrevoets (<bert@berrevoets.net>) — Berrevoets Systems
- Claude Opus 4.6 — co-author of 24 of the 2026-03 commits
- Claude Opus 5.5 — co-author of the 2026-10 AI agent setup
- Claude Fable 5.2 — co-author of the 2026-12 code scanning fix and Marketplace publishing changes

## [Unreleased]

### Added

Author: *Bert Berrevoets*

- MIT licence ([LICENSE](LICENSE))
- Azure DevOps support (PR #33): repositories on `dev.azure.com`, `*.visualstudio.com` and the SSH form show
  their active pull requests and WIQL-selected work items; Azure DevOps PAT and filters in the settings

### Changed

Author: *Bert Berrevoets*

- AI agent setup: `CLAUDE.md` moved to [AGENTS.md](AGENTS.md), the single instruction file for Claude Code,
  Codex and other agents, with a `CLAUDE.md` stub that imports it; markdownlint at 180 characters (was 120);
  the repo-init blocks in `.gitignore` and `.gitattributes`; a Conventions section in the README. `CLAUDE.md` is
  no longer git-ignored: it was meant to be local-only on 2026-03-08 but was committed again the same day
- Marketplace publishing uses **trusted publishing** instead of a stored access token: `release.yml` signs in
  with the run's GitHub identity ([get-marketplace-credential.ps1](.github/scripts/get-marketplace-credential.ps1))
  against the publisher's Trusted Publishing policy, and the secret `VS_MARKETPLACE_PAT` is no longer used. A
  manual run with `signin_check_only` tests the sign-in without building or publishing
- GitHub Flow: `main` is now the default and only long-lived branch; the former `Development` branch (same
  tree as `main`) and its ruleset were removed. `ci.yml` now runs on pushes and pull requests to `main`, and
  every merge to `main` publishes a new Marketplace version

### Fixed

Author: *Bert Berrevoets*

- Azure DevOps (Codex findings on PR #33): legacy `https://<org>.visualstudio.com` remotes no longer put the
  URL scheme or a user name into the organization; percent-encoded names such as `My%20Project` are decoded,
  encoded again for request paths, and single quotes are doubled in WIQL values
- Release builds on `main` no longer produce `-beta` suffix in tags,
  GitHub Release names, and assembly metadata. The previous "Set stable
  version" step was ineffective because nbgv reads from committed git
  state, not the working tree. Replaced with `SimpleVersion`-based
  release naming and a `StripBetaForRelease` MSBuild target activated
  by `/p:StripPrerelease=true`.
- Fix `StripBetaForRelease` build failure (`AssemblyVersion` empty):
  replaced `$(SimpleVersion)` (not available as MSBuild property) with
  `$(MajorMinorVersion).$(GitVersionHeight)` and explicitly set
  `AssemblyVersion` to prevent .NET SDK `GenerateDepsFile` error.
- Marketplace publishing: `release.yml` now downloads `VsixPublisher.exe` from the NuGet package
  `Microsoft.VSSDK.BuildTools`, pinned to 18.12.1606, instead of using the copy in the build machine's Visual
  Studio. The 18.13 copy there refused the upload of v1.0.31 on 2026-12-20 with `VS30063: You are not authorized`,
  also with a newly made access token, so v1.0.31 exists as a GitHub Release but never reached the Marketplace
- Marketplace publishing: the pinned package ships a newer `Microsoft.Identity.Client` (4.87) than its
  `VsixPublisher.exe` asks for (4.85.2), which stopped the upload of v1.0.32 with `VsixPub0031`. `release.yml` now
  adds a binding redirect to `VsixPublisher.exe.config` before publishing

### Security

Author: *Bert Berrevoets*

- `ci.yml` now limits its `GITHUB_TOKEN` to `contents: read` with an explicit `permissions:` block. This
  resolves code scanning alert #1 (CodeQL rule `actions/missing-workflow-permissions`, open since 2026-03-08).
  The build only checks out the code and uploads the VSIX artifact, so it needs no write access

## [1.0.0] - 2026-03-08

### Added

Author: *Bert Berrevoets*

- `MARKETPLACE.md` -- user-facing overview for the VS Marketplace page,
  separate from the developer-focused README
- Automatic versioning via Nerdbank.GitVersioning (`version.json`)
  - `Development` builds: `1.0.X-beta` (pre-release)
  - `main` builds: `1.0.X` (stable)
- CI workflow (`.github/workflows/ci.yml`) -- builds on push/PR to
  `Development`, uploads VSIX artifact
- Release workflow (`.github/workflows/release.yml`) -- builds on push to
  `main` or manual trigger, creates git tag, GitHub Release with VSIX,
  and publishes to VS Marketplace
- VS Marketplace publish manifest (`publishManifest.json`)
- Extension icon (`Images/Icon.png`, 128x128) and preview image
  (`Images/PreviewImage.png`, 200x200) displayed in the VS2026
  Extensions Manager
- Icon and PreviewImage metadata references in extension entrypoint
- HTML-formatted extension description with features, getting started
  steps, and author credit in Extensions Manager
- `MoreInfo` URL and search tags in extension metadata
- VS2022 installer compatibility note in README.md
- PAT cleanup step in uninstall instructions
- Usage section in README.md explaining menu location and tool window
- First-install restart note for settings page visibility
- TESTREPORT.md with initial testing results and feedback
- Installation and testing documentation in README.md with step-by-step
  instructions for VSIX install, F5 debugging, and uninstalling
- VS version compatibility note (requires VS2026 / 17.14+, not VS2022)
- Test checklist covering activation, repo detection, PAT config,
  auto-refresh, solution monitoring, manual refresh, and UI theming
- Installation section in CLAUDE.md for development reference
- GitHub API integration via Octokit.net for fetching issues and pull
  requests
- `GitRepositoryDetector` service to parse `.git/config` and detect
  GitHub remote owner/repo
- `GitHubService` for fetching open issues, pull requests, and user
  repository summaries
- Data models: `IssueModel`, `PullRequestModel`, `RepoInfo`,
  `ItemsResult`, `RepositorySummaryModel`
- `GitInfoToolWindowViewModel` with full data-binding for issues,
  PRs, and repository lists
- WPF tool window UI (`GitInfoToolWindowContent.xaml`) with styled
  lists for issues, pull requests, and repository summaries
- Configurable settings (PAT and auto-refresh interval) via
  Tools > Options > Git Info Extension
- Auto-refresh background loop with configurable interval
- Solution monitor loop (3-second poll) to detect solution open, close,
  and switch events and trigger immediate refresh
- Concurrency guard (`SemaphoreSlim`) to prevent overlapping data loads
- DI registration for services in `GitInfoExtensionEntrypoint`
- CLAUDE.md with project guidance for Claude Code
- CHANGELOG.md

### Changed

Author: *Bert Berrevoets*

- `publishManifest.json` now points `overview` to `MARKETPLACE.md`
  instead of `README.md`
- Renamed extension from "GitHub Info" to "Git Info" to prepare for
  multi-provider support (e.g. Azure DevOps)
- Renamed project directory `GithubInfoExtension` to `GitInfoExtension`
- Renamed solution file to `GitInfoExtension.slnx`
- Renamed model classes: `GitHubIssueModel` to `IssueModel`,
  `GitHubPullRequestModel` to `PullRequestModel`,
  `GitHubRepositorySummaryModel` to `RepositorySummaryModel`,
  `GitHubItemsResult` to `ItemsResult`, `GitHubRepoInfo` to `RepoInfo`
- Renamed settings class from `GitHubSettings` to `GitInfoSettings`
- Renamed tool window classes: `GitHubInfoToolWindow` to `GitInfoToolWindow`,
  `GitHubInfoToolWindowCommand` to `GitInfoToolWindowCommand`,
  `GitHubInfoToolWindowContent` to `GitInfoToolWindowContent`,
  `GitHubInfoToolWindowViewModel` to `GitInfoToolWindowViewModel`
- Updated namespace from `GithubInfoExtension` to `GitInfoExtension`
- Updated all display names from "GitHub Info" to "Git Info"
- Settings category ID changed from `githubInfoExtension` to
  `gitInfoExtension` (users will need to re-enter their PAT after upgrade)
- Menu location changed to **Extensions > Git Info**
- Settings location changed to **Tools > Options > Git Info Extension**

### Removed

Author: *Bert Berrevoets*

- Old `GithubInfoExtension` project directory and namespace (replaced
  by `GitInfoExtension`)

## [0.0.1] - 2026-03-07

### Added

Author: *Bert Berrevoets*

- Initial VS2026 extension scaffold with Hello World tool window
- Extension entrypoint, command, tool window, and XAML content
- Initial README documenting the VS2026 extension concept
