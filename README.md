<div align="center">

<img src="docs/assets/logo.svg" alt="bluelink-mcp logo" width="112" height="112">

# bluelink-mcp

**Talk to your Hyundai or Kia.**

An open-source [Model Context Protocol](https://modelcontextprotocol.io) server for **Hyundai Bluelink** and **Kia Connect** (formerly UVO). It lets Claude and other AI assistants check your car's charge, fuel, range, locks and location, and, if you allow it, pre-heat the cabin, lock the doors or start charging. Install it with Homebrew, run it in Docker, or add it to Claude Desktop in one click.

[![CI](https://github.com/mattoddie/bluelink-mcp/actions/workflows/ci.yml/badge.svg)](https://github.com/mattoddie/bluelink-mcp/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/mattoddie/bluelink-mcp?sort=semver)](https://github.com/mattoddie/bluelink-mcp/releases)
[![Container image](https://img.shields.io/badge/ghcr.io-mattoddie%2Fbluelink--mcp-2496ED?logo=docker&logoColor=white)](https://github.com/mattoddie/bluelink-mcp/pkgs/container/bluelink-mcp)
[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

**[mcp.mattoddie.dev/bluelink](https://mcp.mattoddie.dev/bluelink/)**

[Quick start](#quick-start) · [Documentation](https://mcp.mattoddie.dev/bluelink/docs/) · [Tool reference](docs/tools.md) · [Contributing](CONTRIBUTING.md)

<a href="https://www.youtube.com/watch?v=LI47clju2HE"><img src="docs/assets/trailer.jpg" alt="Watch the bluelink-mcp trailer on YouTube (1:06)" width="640"></a>

▶️ **[Watch the one-minute trailer](https://www.youtube.com/watch?v=LI47clju2HE)**

</div>

---

It's built on [`hyundai_kia_connect_api`](https://github.com/Hyundai-Kia-Connect/hyundai_kia_connect_api), the library behind the Home Assistant Kia/Hyundai integration. Hyundai and Kia work in most regions, and Genesis in some; see [Compatibility](docs/compatibility.md). The name and settings say Bluelink (`BLUELINK_*`), but they cover Kia Connect too: for a Kia, set `BLUELINK_BRAND=kia`.

> **"Is the car charged, and is it locked?"**
> *The Santa Fe is at 80% (about 52 km of electric range, 610 km total with fuel) and finished charging at 06:10. All doors are locked and the windows are closed. Bluelink last heard from it 25 minutes ago.*

> **"Warm the EV6 up for 15 minutes."**
> *Done. The Kia confirmed it, so the cabin is heating to 21 °C for 15 minutes. It's at 64%, so there's plenty of charge for that.*

> [!NOTE]
> This is an unofficial project and isn't affiliated with Hyundai, Kia or Genesis. Their APIs are undocumented and change without notice.

## Tools

| Tool | What it does | Needs |
| --- | --- | --- |
| `bluelink_list_vehicles` | Vehicles on the account | |
| `bluelink_get_vehicle_status` | Last reported battery/fuel, range, charging, climate, locks, doors, windows, tyres, warnings and charging schedule. Doesn't wake the car. | |
| `bluelink_refresh_vehicle_status` | Wakes the car for live data. Rate limited (see below). | |
| `bluelink_get_vehicle_location` | Latitude/longitude, map link and optional address | location |
| `bluelink_get_trips` | A day's trips, or a month's summary | |
| `bluelink_get_energy_usage` | Daily energy use for driving, climate, electronics and battery care | |
| `bluelink_get_command_status` | Result of an earlier command | |
| `bluelink_lock_vehicle` | Lock the doors | writes |
| `bluelink_close_windows` | Close all four windows (there is no tool to open them) | writes |
| `bluelink_start_climate` / `bluelink_stop_climate` | Pre-condition the cabin: temperature, duration, defrost, heated rear window/mirrors and steering wheel, seats | writes |
| `bluelink_start_charging` / `bluelink_stop_charging` | Start or stop charging | writes |
| `bluelink_set_charge_limits` | AC/DC charge limits (EVs; most plug-in hybrids don't support this) | writes |
| `bluelink_start_battery_conditioning` / `bluelink_stop_battery_conditioning` | Warm or cool the high-voltage battery (EVs, `europe-cci` only) | writes |
| `bluelink_set_charging_current` | Limit the AC charging current (100, 90 or 60%) | writes |
| `bluelink_open_charge_port` / `bluelink_close_charge_port` | Open or close the charge port door | writes |
| `bluelink_set_charging_schedule` / `bluelink_set_departure_schedule` | Scheduled off-peak charging, and the two departure times with their pre-conditioning | writes |
| `bluelink_flash_hazard_lights` | Flash the hazards to find the car | writes |
| `bluelink_sound_horn_and_flash_lights` | Sound the horn and flash the hazards | writes |
| `bluelink_unlock_vehicle` | Unlock the doors | writes + unlock |

Every tool takes an optional `vehicle` (name, VIN or ID). You can leave it out if the account has one car.

## Quick start

You need a Hyundai Bluelink or Kia Connect account that works in the app, and an MCP client such as [Claude Code](https://claude.com/claude-code). The defaults are for a Hyundai in Europe. For a Kia, add `BLUELINK_BRAND=kia`, and outside Europe set `BLUELINK_REGION`.

Pick one of these.

### With Homebrew (macOS or Linux)

Your MCP client starts the server when it needs it, over stdio. There's nothing to keep running and no `MCP_AUTH_TOKEN` to set. Put your app password in a file only you can read, such as `~/.config/bluelink-mcp/password`, then:

```sh
brew install mattoddie/tap/bluelink-mcp

claude mcp add bluelink \
  --env BLUELINK_USERNAME=you@example.com \
  --env BLUELINK_PASSWORD_FILE=/path/to/bluelink-password \
  --env BLUELINK_PIN=1234 \
  -- "$(brew --prefix)/bin/bluelink-mcp"
```

Now ask *"How's the car doing?"* in Claude Code. For a Kia, add `--env BLUELINK_BRAND=kia`. To let it send commands to the car, add `--env BLUELINK_ALLOW_WRITES=true` (see [Safety](#safety)). `brew upgrade` picks up new releases. For Claude Desktop, see [Without the extension](docs/clients.md#without-the-extension), and for pip, see [Running without Docker](docs/deployment.md#running-without-docker).

### With Docker (a long-running service)

Run it once on a server or NAS and connect any number of clients over Streamable HTTP.

```sh
cp example.env .env   # fill in BLUELINK_* (BLUELINK_BRAND=kia for a Kia) and a random MCP_AUTH_TOKEN (openssl rand -hex 32)
docker compose up -d
claude mcp add --transport http bluelink http://<docker-host>:8080/mcp \
  --header "Authorization: Bearer <MCP_AUTH_TOKEN>"
```

Then ask *"How's the car doing?"* For other clients, see [Connecting MCP clients](docs/clients.md). Docker also has a [stdio mode](docs/clients.md#stdio-mode) with `docker run -i`.

### Claude Desktop extension

Download `bluelink-mcp-<version>.mcpb` from the [latest release](https://github.com/mattoddie/bluelink-mcp/releases/latest) and open it, or drag it onto **Settings → Extensions** in Claude Desktop. Fill in your login, region and brand, and choose what Claude may do. One bundle works on macOS, Windows and Linux: Claude Desktop installs Python and the dependencies itself. See [Claude Desktop](docs/clients.md#claude-desktop).

### Claude Code with uv (from a clone)

```sh
git clone https://github.com/mattoddie/bluelink-mcp && cd bluelink-mcp
claude mcp add bluelink \
  -e BLUELINK_USERNAME=you@example.com \
  -e BLUELINK_PASSWORD='your-password' \
  -e BLUELINK_PIN=1234 \
  -e BLUELINK_ALLOW_WRITES=true \
  -- uv run --directory "$PWD" bluelink-mcp
```

For a Kia, add `-e BLUELINK_BRAND=kia`. Other stdio clients use the same command (`uv run --directory /path/to/bluelink-mcp bluelink-mcp`) with the same environment variables.

bluelink-mcp is also listed in the [MCP Registry](https://registry.modelcontextprotocol.io/v0/servers?search=io.github.mattoddie/bluelink-mcp) as `io.github.mattoddie/bluelink-mcp`, so clients that browse the registry can install the Docker image (over stdio) or the Claude Desktop bundle from there.

## Configuration

All settings are environment variables; [`example.env`](example.env) lists and explains them. `BLUELINK_PASSWORD`, `BLUELINK_PIN` and `MCP_AUTH_TOKEN` can also be read from files with `BLUELINK_PASSWORD_FILE`, `BLUELINK_PIN_FILE` and `MCP_AUTH_TOKEN_FILE`.

| Variable | Default | |
| --- | --- | --- |
| `BLUELINK_USERNAME`, `BLUELINK_PASSWORD` | | Your Bluelink or Kia Connect app login (required) |
| `BLUELINK_PIN` | | Your app PIN. Europe needs it for remote commands. |
| `BLUELINK_REGION` | `europe` | `europe`, `europe-cci`, `usa`, `canada`, `australia`, `nz`, `india`, `china`, `brazil` |
| `BLUELINK_BRAND` | `hyundai` | `hyundai` (Bluelink), `kia` (Kia Connect / UVO), `genesis` (Genesis Connect) |
| `BLUELINK_LANGUAGE` | `en` | Response language (Europe) |
| `BLUELINK_ALLOW_LOCATION` | `false` | Register `bluelink_get_vehicle_location` |
| `BLUELINK_LOCATION_PRECISION` | `4` | Decimal places of latitude/longitude to return (4 is about 10 m) |
| `BLUELINK_GEOCODE` | `false` | Add a street address to the location via OpenStreetMap (needs location) |
| `BLUELINK_ALLOW_WRITES` | `false` | Register the command tools |
| `BLUELINK_ALLOW_UNLOCK` | `false` | Also register `bluelink_unlock_vehicle` (needs writes) |
| `BLUELINK_AUDIT_LOG` | | Record every command and live refresh as JSON Lines: a file path, or `stderr` |
| `BLUELINK_MIN_REFRESH_MINUTES` | `10` | Minimum gap between `bluelink_refresh_vehicle_status` calls per car |
| `BLUELINK_MIN_COMMAND_SECONDS` | `60` | Minimum gap before sending the same command to the same car again |
| `BLUELINK_CACHE_SECONDS` | `60` | How long a status read is reused |
| `BLUELINK_LOGIN_RETRY_MINUTES` | `5` | Wait after Bluelink rejects a login before trying again |
| `BLUELINK_TOKEN_FILE` | `~/.config/bluelink-mcp/tokens.json` (`/data/tokens.json` in Docker) | Login token cache. Set it empty to turn caching off. |
| `MCP_TRANSPORT` | `stdio` (`http` in Docker) | `stdio` or `http` |
| `LOG_LEVEL` | `info` | `debug`, `info`, `warning` or `error` |
| `MCP_HTTP_HOST`, `MCP_HTTP_PORT` | `127.0.0.1`, `8080` | HTTP listen address |
| `MCP_AUTH_TOKEN` | | Bearer token clients must send (at least 16 characters). Required for `http`. |
| `MCP_ALLOWED_HOSTS` | | Optional Host header allow-list for DNS rebinding protection |
| `MCP_ALLOWED_ORIGINS` | | Origins browser-based clients may use, when `MCP_ALLOWED_HOSTS` is set |

### Which region and brand?

In the UK and the rest of Europe, start with `europe`, the classic Bluelink and Kia Connect Europe service. Some newer Hyundais and Kias use the CCI/"OneApp" backend instead. If login or status fails with `europe`, try `europe-cci`.

Not every brand is available everywhere. New Zealand is Kia only, and Brazil is Hyundai only. See the [compatibility table](docs/compatibility.md#regions-and-brands).

## Being kind to your car (and your account)

- **Reads come from Bluelink, not the car.** `bluelink_get_vehicle_status` returns what the car last uploaded, which happens when it is switched off, while charging and after commands. Check `last_updated_at`.
- **Waking the car costs something.** `bluelink_refresh_vehicle_status` makes the car's modem report in. Done often, this drains the 12V battery, and Hyundai and Kia limit API calls per day in Europe. It is rate limited per car (`BLUELINK_MIN_REFRESH_MINUTES`).
- **Logins are cached.** Repeated password logins can get an account temporarily blocked, so the server keeps the token in `BLUELINK_TOKEN_FILE` (mode `0600`). The file contains your session tokens (not your password or PIN), so treat it like a password. After Bluelink rejects a login the server discards the cache and waits `BLUELINK_LOGIN_RETRY_MINUTES` before trying again.
- **Commands are slow.** They travel over the mobile network and usually take 20–60 s. With `wait=true` (the default), the tool waits up to about 60 s for the car to confirm, then returns `pending` with an `action_id` to check later; other tools keep working meanwhile. `timeout` means the car didn't answer, not necessarily that nothing happened.

## Safety

The server is read-only unless you set `BLUELINK_ALLOW_WRITES=true`, and `bluelink_unlock_vehicle` needs its own `BLUELINK_ALLOW_UNLOCK=true` switch. Unlocking also needs your confirmation on the server side (see [Unlocking](docs/usage.md#unlocking)), and each command is rate limited per car. Tools carry MCP annotations (read-only, destructive) so clients can ask before running them, and `BLUELINK_AUDIT_LOG` records every command in an audit log. In HTTP mode every request needs the bearer token, so don't expose the port to the internet without TLS in front of it.

## Documentation

| | |
|---|---|
| [Getting started](docs/getting-started.md) | From nothing to your first question |
| [Connecting MCP clients](docs/clients.md) | Claude Code, Claude Desktop, VS Code, Cursor, Codex, stdio |
| [Configuration](docs/configuration.md) | Every setting, and choosing a region and brand |
| [Using bluelink-mcp](docs/usage.md) | Example questions, cached vs live data, commands |
| [Tool reference](docs/tools.md) | Every tool and argument |
| [Security](docs/security.md) · [Deployment](docs/deployment.md) · [Troubleshooting](docs/troubleshooting.md) | Running it well |

## Development

```sh
uv sync
uv run pytest
uv run ruff check . && uv run ruff format --check .
```

The tests use a fake vehicle manager, so they need no car account or network. See [Development](docs/development.md) and the [contributing guide](CONTRIBUTING.md).

## License

[MIT](LICENSE)
