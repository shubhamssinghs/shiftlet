# Shiftlet

**Keep all your Claude desktop accounts signed in on your Mac, and switch between them from the menu bar in one click.**

The Claude desktop app keeps one account signed in at a time, so moving between, say, a personal and a work account means signing out and back in every time. Shiftlet saves each account's login on your Mac and swaps them for you.

<p align="center"><img src="docs/images/menu.png" width="560" alt="Shiftlet menu: Personal and Work accounts with colored badges"></p>

## Install

Paste this into Terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/shubhamssinghs/shiftlet/main/install.sh | bash
```

The installer sets everything up, installs [SwiftBar](https://swiftbar.app) (the free menu bar app Shiftlet runs in) if you don't have it, and detects which account Claude is using.

<p align="center"><img src="docs/images/installer.png" width="620" alt="Installer output in Terminal"></p>

**Requirements:** macOS, the [Claude desktop app](https://claude.ai/download), and [Homebrew](https://brew.sh) or SwiftBar already installed.

## Use

1. **Add an account:** choose **Sign in to another account…**, give it a name, and sign in when Claude restarts. You only sign in once.
2. **Switch:** click any account in the menu. Claude restarts already signed in.

<p align="center"><img src="docs/images/switching.png" width="760" alt="Menu bar while switching: spinner, then a check mark"></p>

| Sign in to another account | Pick a badge: letter, color or photo |
|---|---|
| <img src="docs/images/add-account.png" width="400" alt="Add account dialog"> | <img src="docs/images/badge.png" width="400" alt="Badge options"> |

| Signed in by hand inside Claude? Shiftlet notices | Remove an account |
|---|---|
| <img src="docs/images/mismatch.png" width="400" alt="Mismatch warning with a one-click fix"> | <img src="docs/images/remove.png" width="400" alt="Remove account list"> |

> **Don't use Log out inside Claude.** Logging out ends that login, and you'd have to sign in again. Switch from the Shiftlet menu instead.

Everything is also available from Terminal: `shiftlet help`.

## What it does to your Mac

- Claude keeps its login and local data in `~/Library/Application Support/Claude`. Shiftlet **moves** that folder into `~/Library/Application Support/Shiftlet/<account>` and moves the account you pick back in place. Nothing is copied, decoded or uploaded.
- It never reads your login or tokens, never touches the Keychain, and has **no network access** or telemetry.
- To tell which account is signed in, it only looks at the **names** of the folders Claude creates for Code sessions. When it isn't sure, it asks; it never deletes or moves a saved account on its own.
- Your MCP server settings (`claude_desktop_config.json`) follow you between accounts.
- Removed accounts are kept in Shiftlet's own folder, so you can bring them back with **Restore a removed account…**.
- **It repairs itself.** Every time the menu refreshes it quietly fixes an interrupted switch or leftovers from a crash, and the installer also finds lost logins in the Trash and offers to restore them. Everything it does is logged in `~/Library/Application Support/Shiftlet/.log`.
- Installed files: `~/.local/bin/shiftlet` and `~/SwiftBarPlugins/shiftlet.10s.sh`.

## Good to know

- The first time it restarts Claude, macOS may ask *"SwiftBar wants to control Claude."* Click **Allow**. When it looks for lost logins in the Trash, macOS may ask to let it control Finder.
- Saved logins only work on the Mac where they were created.
- Each saved account keeps its own copy of Claude's data, which can take several GB if you use Cowork.
- If a Claude update changes where it stores data, Shiftlet may need an update. Your saved accounts stay safe in their folder.
- Shiftlet is for switching between **your own** accounts. Don't use it to share accounts or get around usage limits.

## Uninstall

Choose **Uninstall Shiftlet…** in the menu, or run:

```bash
curl -fsSL https://raw.githubusercontent.com/shubhamssinghs/shiftlet/main/install.sh | bash -s -- --uninstall
```

You can keep your saved logins (reinstall later and pick up where you left off) or move them to the Trash. Claude stays signed in to the account it's using.

## License

[MIT](LICENSE). Not affiliated with or endorsed by Anthropic. Claude is a trademark of Anthropic, PBC.
