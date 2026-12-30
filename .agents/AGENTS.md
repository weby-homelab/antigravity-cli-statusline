# Local Agent Instructions

This repository follows **Universal Lean Agentic Testing & TDD v2.0**.

- Active profile: `.agents/testing-profile.yaml`
- Docs-only changes (`README.md`, `CHANGELOG.md`, `screenshots/`) require `T0 / L0` checks only (`git diff --check`).
- Code changes use focused Bash/PowerShell/Python checks during iteration, and `.github/workflows/ci.yml` (Ubuntu, macOS, Windows PS 5.1 + `pwsh`, `test_windows.py`) remains authoritative before merge/release.
