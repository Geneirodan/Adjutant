# Local Home Assistant Voice Assistant

This project listens to a microphone locally with Vosk and sends matched
commands to Home Assistant through its local HTTP API.

## Requirements

- Windows 11
- Python virtual environment in `.venv`
- Vosk Russian model available locally
- A working input device configured in `config.json`
- Home Assistant reachable from this computer

## Configuration

### Home Assistant connection

The installed application reads the URL and token from `config.json`:

```json
"home_assistant": {
  "url": "http://homeassistant.local:8123",
  "token": "your-long-lived-access-token",
  "entity_id": "light.example"
}
```

For local development only, the start scripts may load values from `.env`:

```dotenv
HA_URL=http://homeassistant.local:8123
HA_TOKEN=your-long-lived-access-token
```

The installer does not copy `.env` to the installed application. If you put a
real token in `config.json`, keep that file private and do not commit it.

Do not commit `.env` or share its contents.

### Assistant settings

Edit `config.json` for installed-app settings:

- `device` — sounddevice input device index;
- `home_assistant.entity_id` — target light entity;
- `names` — recognized names;
- `commands` — recognized command word sets and Home Assistant services.

For `strict_order: false`, command words may be spoken in any order.

## Start

To run the system-tray application from PowerShell:

```powershell
.\start-tray.ps1
```

From Command Prompt or by double-clicking:

```cmd
start-tray.cmd
```

The scripts load `.env` when present and start the tray application from
`.venv`.

## Install and start with Windows

Build the Windows executable first:

```powershell
.\build.ps1
```

This creates `dist\Adjutant.exe` using PyInstaller and includes the Vosk
runtime required by the standalone application. Then run the installer from
PowerShell:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\install.ps1
```

The installer copies the packaged application to `%LOCALAPPDATA%\Adjutant` and
registers Adjutant as a per-user Windows application. It creates a Start Menu
entry, one automatic startup entry, and an Installed Apps entry. The startup
entry is stored in the current user's `Run` registry key and launches
`Adjutant.exe` directly; it does not depend on Python or PowerShell at Windows
login. As a result, Task Manager identifies the process as `Adjutant.exe`.

The application stores `config.json` beside the installed executable. If it
does not exist, the application creates it on first launch. After
installation, edit:

```text
%LOCALAPPDATA%\Adjutant\config.json
```

When `Adjutant.exe` starts without a `config.json`, it creates a default
configuration beside the executable.

The installer requires `dist\Adjutant.exe`. Rebuild it with `build.ps1` after
changing the source code, then run the installer again.

## Automatic GitHub Releases

Every push to `main` (including a merged `dev` pull request) starts the
`Release Adjutant` workflow. It builds two release assets:

- `Adjutant.exe` — standalone tray application;
- `Installer-x64.exe` — independent Windows installer created with Inno Setup.

The installer includes the application and default configuration, creates the
Start Menu entry and automatic startup registration, and does not require
Python or PowerShell on the target PC.

Its uninstaller asks whether to save `config.json` to
`Desktop\Adjutant-config-backup` before removing the application.

Each release is tagged as `v1.0.<run number>`. The same version is applied to
the GitHub release and the Inno Setup installer.

Every push to `dev` runs the `Check Adjutant` workflow. It runs the unit tests
and verifies that `Adjutant.exe` can be built successfully.

To remove the installed copy, run:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\uninstall.ps1
```

The uninstaller asks for confirmation before removing the app and offers to
save `config.json` to a timestamped backup folder on the Desktop.
It removes the legacy Startup shortcut, the `Adjutant` registry startup entry,
the Start Menu entry, and the Installed Apps entry.
The source project directory is not deleted.

## Windows system tray

To run the assistant without a console window:

```powershell
.\start-tray.ps1
```

or double-click [start-tray.cmd](./start-tray.cmd).

The tray icon starts the voice recognition loop in the background. Right-click
the icon and use **Select microphone** to choose from the current input
devices. The selected device is saved to `config.json`, and recognition is
restarted automatically on that device. Choose **Exit** to stop the microphone
stream and close the application. The menu and tray tooltip show the current
Home Assistant connection status.

## Project structure

```text
main.py                   Entry point kept for simple startup
tray.py                   Windows system tray entry point
assistant/
  app.py                  Vosk recognition loop and application orchestration
  audio.py                Input device discovery and persistence
  commands.py             Phrase normalization and command matching
  config.py               JSON configuration loading and saving
  home_assistant.py       Local Home Assistant REST client
config.json               Non-secret assistant settings
.env                      Local secrets, excluded from Git
assets/adjutant.ico       Windows shortcut icon
assets/adjutant.png       Tray icon image
start-tray.ps1            Windowless tray launcher
start-tray.cmd            Command Prompt tray launcher
requirements.txt          Python dependencies
build.ps1                 PyInstaller build script
installer/Adjutant.iss    Independent Windows installer definition
install.ps1               Windows installer and Startup registration
uninstall.ps1             Windows uninstaller with configuration backup
```

The Adjutant icon is a local project asset generated by
`tools/generate_icon.py`.

## Supported commands

The default configuration recognizes commands such as:

```text
адъютант, включи свет
адъютант, выключи свет
дежурный, свет включи
```

The recognized Russian words remain configurable in `config.json`; console
status messages are in English.

## Home Assistant API

For a matched command, the program calls the configured Home Assistant
service, for example `light.turn_on` or `light.turn_off`, with the configured
`entity_id`. Requests use a five-second timeout.
