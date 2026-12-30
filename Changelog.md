# Changelog

## [3.1.0] - 2026-12-30
### Added
- Passwordless `sudo` for the default non-root user when the runtime allows privilege escalation
- `SECURITY.md` with private vulnerability reporting
- Renovate config for dependency, Action, and base-image digest updates
- Weekly and manual image republish so `:latest` does not stay stale between merges
- Provenance and SBOM attestations on published images

### Changed
- Pinned the Alpine base image by version and digest, and upgraded packages at build time
- Pinned k6 to v2.4.0 and verified the official SHA-256 for linux/amd64 and linux/arm64
- Pinned Oh My Zsh to a specific commit instead of piping the install script from the internet
- Default runtime user is now UID 1000 (`cluster`)
- GitHub Actions are pinned to commit SHAs and current majors
- Sample Deployment pulls `:latest` with `imagePullPolicy: Always`

### Compatibility
- The container and `kubectl exec` sessions now start as UID 1000 instead of root
- Use `sudo` for root tasks such as `apk add` when privilege escalation is allowed
- If the namespace sets `allowPrivilegeEscalation: false`, sudo will not work; use `kubectl debug --profile=sysadmin` or `runAsUser: 0`
- PostgreSQL client moves to 19.x with Alpine 3.25
- k6 moves to the 2.x line (v2.4.0)

## [3.0.0] - 2025-10-08
### Added
- 🐴 ASCII donkey mascot with colorized welcome message
- Auto-updating k6 load testing tool (fetches latest version)
- Zsh as default shell with Oh My Zsh configuration
- Multi-shell auto-switching capability

### Changed
- **BREAKING**: Converted from Job to Deployment for continuous operation
- Replaced vegeta with k6 for modern load testing
- Optimized Docker layers for smaller image size (~220MB)
- Enhanced README with comprehensive usage examples

### Removed
- All timeout configurations (RUNTIME env, ttlSecondsAfterFinished)
- MongoDB tools (reduced bloat)
- Separate kickstart.sh script (consolidated into Dockerfile)