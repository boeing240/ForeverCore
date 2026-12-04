# ForeverCore + Docker

[![docker-image](https://github.com/boeing240/ForeverCore/actions/workflows/docker-image.yml/badge.svg)](https://github.com/boeing240/ForeverCore/actions/workflows/docker-image.yml)
[![ghcr.io](https://img.shields.io/badge/ghcr.io-forevercore%3Aforever--bots-2496ED?logo=docker&logoColor=white)](https://github.com/boeing240/ForeverCore/pkgs/container/forevercore)
[![license](https://img.shields.io/badge/license-GPL--2.0-blue)](COPYING)

A self-hosted **WoW Forever 1.60.x** server with player bots — MySQL, worldserver and bnetserver in
containers, built from this fork's `forever-bots` branch. No Windows build, no C++ toolchain; the game
client stays on your PC. The image is rebuilt every week from `Karrz1/ForeverCore:forever-bots`, so it
does not fall behind upstream fixes.

```powershell
git clone --depth 1 --branch docker https://github.com/boeing240/ForeverCore.git forever-docker
cd forever-docker && cp .env.example .env       # set DB passwords, DATA_DIR, CLIENT_DIR
powershell -File docker/scripts/make-certs.ps1  # local CA + certificate for trinity.actual.battle.net
powershell -File docker/scripts/fetch-db.ps1    # world/hotfixes from the official DB release
docker compose up -d                            # MySQL + worldserver + bnetserver
```

Then, once: `powershell -File docker/trust-windows.ps1` (administrator — trusts the CA, adds the hosts
line) and `docker compose run --rm extract` (maps/navmesh from your own client). Accounts are created in
the worldserver console with `bnetaccount create`; the game is started through `WoWForeverLauncher.exe`,
realm `Trinity`, bots with `/fb`.

**Full guide:** [docker/README.md](docker/README.md). Linux/macOS hosts work the same way — only the two
PowerShell helpers become the `bash` scripts next to them.

---

## Upstream ForeverCore

Built on [TrinityCore](https://github.com/TrinityCore/TrinityCore). ForeverCore is our own core now, made for the WoW Forever client, the same way other cores use TrinityCore as their base.

### [Download latest launcher](https://github.com/Karrz1/Karrz-playerbots-wow-forever/releases/latest/download/WoWForeverLauncher.exe)

Built ForeverCore yourself, or joining a friend? Put `WoWForeverLauncher.exe` in any folder, start it, pick join and
enter the server's address. Send the same link to friends who want to join.

A server for the **WoW Forever client (Classic 1.60.1, build 70938)**, based on TrinityCore. Older supported builds (70888, 70790 and the rest in `repack/client-builds.txt`) keep working.

- Blizzlike: it plays like Blizzard's realms. Fixes come from real game data or fix the server itself.
- No custom items, quests or rates. Every option starts at Blizzard's setting.
- Free to copy, change and share under the GPL-2.0.

**Want to play?** Download the Windows repack from the
[latest release](https://github.com/Karrz1/Karrz-playerbots-wow-forever/releases/latest) (the
`WoW-Forever-Bots-<version>.zip` file). You turn bots on or off when you start it.

## Run the server in Docker (this fork)

A complete self-hosted server — MySQL, worldserver, bnetserver — in containers, built from this branch
(`forever-bots`: TrinityCore + the PlayerbotV2 bot module). No Windows build and no C++ toolchain needed;
the client stays on your PC.

**Image:** `ghcr.io/boeing240/forevercore:forever-bots` (plus immutable `sha-<commit>` tags), built and
published by [`.github/workflows/docker-image.yml`](.github/workflows/docker-image.yml).

### Quick start

```powershell
git clone --depth 1 --branch docker https://github.com/boeing240/ForeverCore.git forever-docker
cd forever-docker
cp .env.example .env                              # set DB passwords, DATA_DIR, CLIENT_DIR

powershell -File docker/scripts/make-certs.ps1    # own CA + certificate for trinity.actual.battle.net
powershell -File docker/trust-windows.ps1         # once, as administrator: trust the CA, add the hosts line
docker compose run --rm extract                   # maps/vmaps/mmaps from your own client (30-120 min, once)
powershell -File docker/scripts/fetch-db.ps1      # world/hotfixes from the official DB release + auth/characters/playerbot
docker compose up -d                              # first start imports the databases (20-40 min)
docker compose logs -f worldserver | Select-String "ready"
```

Create your account in the server console — `docker attach wf-worldserver`, then
`bnetaccount create you@local yourpassword` (and `account set gmlevel you@local 3 -1` for GM commands),
leave the console with `Ctrl+P`, `Ctrl+Q` — **not** `Ctrl+C`.

Start the game with `WoWForeverLauncher.exe` (it injects the world key into the client), log in to realm
`Trinity`, open the bot window with `/fb` or call them with `.summon all`.

### Layout

| Path | What it is |
|---|---|
| `docker-compose.yml` | db + worldserver + bnetserver, plus the `extract` profile |
| `Dockerfile` | multi-stage build of the core (`TOOLS=1`, `BUILD_PLAYERBOT_V2=1`) |
| `docker/entrypoint.sh` | first start: renders `*.conf.dist` into `./conf` with `db`/`/data`/`/logs`/`/certs` |
| `docker/conf.d/` | realm 70, Classic rules, bot presets — `zz-9-local.conf` is yours, nothing overwrites it |
| `docker/db/init/` | SQL applied to a fresh MySQL volume |
| `docker/certs/` | local CA + `trinity.actual.battle.net` certificate |
| `docker/scripts/` | `fetch-db`, `make-certs` |

Configs live on the host in `./conf`; edit them and run `docker compose restart worldserver`. Characters and
databases stay in the `wowforever_dbdata` volume and survive image rebuilds. Every `Rate.*` is 1 (Blizzard's
values); solo raids, no attunements and open AQ gates are switched on in `conf/zz-1-wow-forever-realm.conf`.

### Updating to upstream fixes

The workflow merges `Karrz1/ForeverCore:forever-bots` into this branch every Monday and rebuilds; run it by
hand with *Actions → docker-image → Run workflow* (`upstream_ref` can be any branch, tag or commit).
Locally: `docker compose pull && docker compose up -d`. Database updates are applied by worldserver at start.

Building the image yourself instead: `docker compose build` and set `IMAGE=forevercore:local` in `.env`.

### Client builds

`docker/entrypoint.sh` writes `Realm.AlsoAcceptBuilds` (env `ACCEPT_BUILDS`, default `71139`) into both
`worldserver.conf` and `bnetserver.conf`, and `Network.SkipBuildAuthKeyCheck = 1` — the 71139 client has no
known auth key. The realm itself stays on the build the database ships with; a newer client joins it through
`AlsoAcceptBuilds`. When Blizzard ships another build, add it: `ACCEPT_BUILDS=71139,71250 docker compose up -d`.

Config files are read from `/opt/forever/etc/worldserver.conf.d` — that is where the core looks for
`<conf>.d`, **not** next to the `-c` file. In this stack that directory is `docker/conf.d` (mounted read-only);
add your own overrides there, they load in alphabetical order and the last value wins.

### Troubleshooting

- **The launcher cannot find the game** — it searches Desktop, Downloads, Documents and drive roots for 25 s only;
  a client under `Program Files` is often missed, pick the folder once (it is saved in
  `%APPDATA%\forever-launcher\client.txt`).
- **Login works, realm list is empty** — `worldserver` is not up, or `auth.realmlist.flag != 0`.
  A realm row whose `gamebuild` differs from the client is hidden too: either add the build to
  `Realm.AlsoAcceptBuilds` (see above) or set `UPDATE auth.realmlist SET gamebuild=<build> WHERE id=70`.
- **`WOW51900319` on login** — the client build is not accepted (see above) or `Network.SkipBuildAuthKeyCheck`
  is 0; check `docker compose logs worldserver | Select-String "HandleAuthSession"`.
- **WOW51900319 / "server identity check failed"** — the CA is not trusted (`trust-windows.ps1`) or the game
  was not started through the launcher.
- **`database structure is not up to date`** — the first import did not finish: `docker compose logs db`.
- **Ports taken** — 3307 (MySQL, debug only), 8085, 1119, 8081.
- **Start over** — `docker compose down -v` (characters are lost).

Полное руководство на русском: [docker/README.md](docker/README.md).

## Build it with us

ForeverCore is made by the people who play on it. Every bug report, fix and packet capture makes it better for everyone,
so jump in:

- **Found a bug?** Open an [issue](https://github.com/Karrz1/ForeverCore/issues/new/choose). Say what happens, what
  should happen, and the ids of the quest, NPC, item or spell if you have them.
- **Have a fix?** Send a pull request against `forever` (or `forever-bots` for the bots). One fix per pull request,
  and say where the data comes from (sniff, Wowhead, Questie, a video). [CONTRIBUTING.md](CONTRIBUTING.md) has the
  few rules for SQL and C++.
- **Want to talk it over first, or need help?** Come say hi on our [Discord](https://discord.gg/eJt62dDh54).
- **Have packet captures or WDB caches from the official Forever realms?** Share them on Discord. They are the best
  source we have.

## Branches

- `forever`: the core.
- `forever-bots`: the same core plus the optional player bots (this branch). Bots stay off until you turn them on.

The repack is built from a tagged `forever-bots` commit.

## Switches

All in `worldserver.conf`. Leave them at 0 for the normal Blizzard game, or turn on what you want for your own server.
More on each one: [doc/OptionalServerOptions.md](doc/OptionalServerOptions.md) and the notes in `worldserver.conf.dist`.

| Switch | Normal | Turned on |
|---|---|---|
| `Instance.IgnoreAttunement` | 0 | No attunement quest or item needed for dungeons and raids |
| `Instance.AhnQirajGatesOpen` | 0 | The Ahn'Qiraj gates stand open |
| `Instance.MoltenCoreSkipRunes` | 0 | Molten Core runes count as done; Majordomo and Ragnaros are up from the start |
| `Instance.MoltenCoreRagnarosReady` | 0 | Ragnaros can be fought at once, no Majordomo talk |
| `Instance.MoltenCoreHoundsLinked` | 0 | Core Hound packs must die together, as in 1.12 |
| `Instance.BindOnEntry`, `Instance.PersistRaidTrash` | 0 | Raid lock when you walk in; killed trash stays dead until the reset |
| `Classic.ForeverCreatureHealth` | 0 | Creature health from sniffed Forever creatures instead of the vanilla numbers |
| `Classic.ForeverKillXp` | 0 | Kill XP for lower level mobs from the Forever sniff formula |
| `Classic.Shop.Enabled` | 0 | In-game store |
| `Forever.VanillaAoE` | 0 | Vanilla Consecration and Improved Blizzard |
| `Classic.AdventureGuide` | 0 | The Adventure Guide is shown |
| `Respawn.DynamicOpenWorld` | 0 | Open world respawns speed up when lots of players are around (thanks SIN) |
| `Instance.NefarianCapAdds` | 0 | Nefarian phase 1 calls at most 42 drakonids |

These follow Forever's own changes and are on by default:

| Switch | Default | What it does |
|---|---|---|
| `Classic.Respawn.Level1to10Pct` ... `Level31to60Pct` | 50, 70, 85, 100 | Faster respawns in low level zones. All 100 = off |
| `Classic.CreatureHealth.RaiseFromLevel`, `.RaiseAt60Pct`, `.Raids` | 20, 20, 0 | More health for higher level creatures, up to +20% at 60, not in raids |
| `Forever.DayCycle.Speed` | 1 | Day and night speed, 1 to 24. Players can use `.time day`, `.time night` and `.time auto` for themselves |

All `Rate.*` settings are 1, and the auction house bot is off.

## Build

You need a C++20 compiler, CMake, MySQL 8, Boost and OpenSSL (versions: TrinityCore's
[install guide](https://trinitycore.info/install)).

```
git clone -b forever https://github.com/Karrz1/TrinityCore.git ForeverCore
cmake -S ForeverCore -B build -DSERVERS=1 -DSCRIPTS=static -DTOOLS=1
cmake --build build --config RelWithDebInfo
```

Then follow [doc/ForeverSetup.md](doc/ForeverSetup.md): the database release, the config lines the client needs, map
extraction, the login certificate, and how to let other people play. For a Linux server see
[doc/LinuxServerSetup.md](doc/LinuxServerSetup.md).

## Bots

The bots are a module in `src/modules/PlayerbotV2` (this branch). Without it, or with `Playerbot.Enable = 0`, the
server runs exactly like `forever`.

```
git clone -b forever-bots https://github.com/Karrz1/TrinityCore.git ForeverCore-bots
cmake -S ForeverCore-bots -B build -DSERVERS=1 -DSCRIPTS=static -DBUILD_PLAYERBOT_V2=1
cmake --build build --config RelWithDebInfo --target worldserver
```

Turn them on in `playerbot.conf` (`Playerbot.Enable`, `Playerbot.World.Enable`). World PvP bots and the bot chat
program are off by default. Database setup for the bots: [src/modules/PlayerbotV2/INSTALL.md](src/modules/PlayerbotV2/INSTALL.md).
Other modules go in `src/modules/` too, see [src/modules/README.md](src/modules/README.md).

New in 0.1.37:

- `.bot lead on` / `.bot lead off`: your bot tank leads the dungeon (also the Tank leads button in the bot panel).
- `/fb plates`: enemy nameplates only in combat (add-on option).
- Open a trade window with one of your bots to give it items or take items from it.
- `Playerbot.Raid.Talk` (default 1): raid chat from bots in a raid of more than 15 with a player, 0 off, 1 normal, 2 chatty.

## Thanks

- [TrinityCore](https://github.com/TrinityCore/TrinityCore) and everyone in [AUTHORS](AUTHORS).
- advocaite, who started the `forever` branch.
- [VMaNGOS](https://github.com/vmangos/core) for the vanilla world, [CMaNGOS classic-db](https://github.com/cmangos/classic-db)
  and [Questie](https://github.com/Questie/Questie) for quest, spawn and drop data.
- The AnoCore project, for Forever quest data and spawns.
- SIN, for the dynamic open world respawns.
- Everyone who sent fixes, bug reports and packet captures.

Not made or supported by the TrinityCore team or by Blizzard Entertainment, so please don't ask them about it. No game
files are included: you need your own client. GPL-2.0, see [COPYING](COPYING).
