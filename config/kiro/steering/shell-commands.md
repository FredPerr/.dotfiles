---
inclusion: always
---
# Shell Command Formatting
- Start every command with its executable (`node`, `go`, `cargo`, `pnpm`...), with no inline `VAR=VALUE` prefix.
- To pass environment variables, use the first option the tool supports:
  1. a project `.env` file or a sourced script
  2. a separate `export VAR=VALUE` step before the command
  3. `env VAR=VALUE <command>`, only when the permission rules allow `env`
  4. a wrapper script, Makefile or npm script
