
# Development Environment

This project uses a Nix-based development environment.

## Dependency Management

Dependencies are managed by three distinct systems:

- **Nix** manages development tools and executables, including
  Python, uv, Bun, OpenCode, Git, and the Boot.dev CLI.
- **uv** manages Python project dependencies.
- **Bun** manages JavaScript/TypeScript project dependencies.

Do not mix these responsibilities.

## Nix

- The Nix dev shell is the authoritative source for development
  tools and their versions.
- Do not install or upgrade system tools using curl scripts,
  go install, pip, npm, bun, or other package managers.
- Do not install tools into the user's home directory.
- Do not use an alternative executable to bypass a pinned
  Nix package version.
- If a required tool is missing or outdated, stop and report
  the problem. Propose a Nix configuration change.
- Do not update flake.lock or Nix inputs without approval.

## Python

- Use uv for Python project dependencies.
- Record dependency changes in pyproject.toml and uv.lock.
- Use the Nix-provided Python interpreter.
- Do not install Python interpreters using uv.
- Do not use pip to install dependencies globally.

## JavaScript / TypeScript

- Use Bun for project-local dependencies.
- Record dependency changes in package.json and bun.lock.
- Keep node_modules out of Git.
- Do not install JavaScript packages globally.
- Ask before introducing a new package manager.

## Agent Behavior

- Do not modify the host development environment.
- Do not install executables outside the project directory.
- Do not silently work around dependency or version problems.
- When a task requires changing the dependency architecture,
  explain the proposed change and request approval first.
- Prefer reporting a blocked task over bypassing these rules.

