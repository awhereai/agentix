# Agentix

Interactive AI agent terminal interface.

## Installation

### macOS / Linux

```bash
curl -fsSL https://raw.githubusercontent.com/awhereai/agentix/main/install.sh | bash
```

### Windows (PowerShell)

```powershell
irm https://raw.githubusercontent.com/awhereai/agentix/main/install.ps1 | iex
```

### From source

Requires [Rust](https://rustup.rs):

```bash
git clone https://github.com/awhereai/contextual.git
cd contextual/apps/agentix
cargo install --path .
```

## Usage

Start an interactive session:

```bash
agentix
```

Start a named session:

```bash
agentix session --name my-project
```

List all sessions:

```bash
agentix sessions
```

## Commands

| Command    | Description               |
| ---------- | ------------------------- |
| `/help`    | Show available commands   |
| `/clear`   | Clear the screen          |
| `/history` | Show conversation history |
| `/t`       | Toggle theme              |
| `/exit`    | Exit the session          |

## License

MIT
