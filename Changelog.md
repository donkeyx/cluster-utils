# Changelog

## [Unreleased]
### Changed
- Oh My Zsh now comes from the Alpine oh-my-zsh package (snapshot 0_git20260524) instead of a git checkout pinned to fb8eb6c from 2026-12-29, so it is a bit older. It still lives in ~/.oh-my-zsh
- Weekly rebuild skips the Docker layer cache so apk upgrade actually picks up Alpine security fixes
- PRs build amd64 only and smoke test that every tool runs, the user is UID 1000, sudo works and the welcome prints
- Build k6 v2.4.0 from source with Go 1.27.5 and golang.org/x/net v0.64.0, instead of the official binary, to clear the Go CVEs in it

## [4.0.0] - 2026-12-30
### Breaking changes
- Default user is now UID 1000 (`cluster`), not root. `kubectl exec` and `docker exec` sessions start as that user.
- For root tasks such as `apk add`, use passwordless `sudo` when the runtime allows privilege escalation.
- If privilege escalation is blocked (`allowPrivilegeEscalation: false` or equivalent), `sudo` will not work. Use `kubectl debug --profile=sysadmin` or run the container as `runAsUser: 0`.
- Base image is Alpine 3.25, pinned by digest.
- k6 is on the 2.x line (v2.4.0). Recheck load-test scripts and thresholds written for earlier k6 releases.
- PostgreSQL client is 19.x (`psql` 19). Recheck scripts that assumed the previous client major.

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
- GitHub Actions are pinned to commit SHAs and current majors
- Sample Deployment pulls `:latest` with `imagePullPolicy: Always`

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