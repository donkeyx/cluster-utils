# Security Policy

## Supported versions

Security fixes land on `master` and in the images published from that branch (`donkeyx/cluster-utils` and `ghcr.io/donkeyx/cluster-utils`). Older tags are not patched in place.

## Reporting a vulnerability

Please report suspected vulnerabilities privately. Do not open a public GitHub issue.

Use [GitHub private vulnerability reporting](https://github.com/donkeyx/cluster-utils/security/advisories/new) for this repository.

Include the affected image tag or commit, a short description of the issue, and reproduction steps if you have them. You should receive an acknowledgement within a few days.

## Scope

This policy covers the container image, Kubernetes manifest, and GitHub Actions workflows in this repository. Findings in bundled third-party tools (Alpine packages, k6, Oh My Zsh) are in scope when they affect the published image.
