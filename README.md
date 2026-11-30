# OSSEC Docker

Official Docker image for the [OSSEC](https://www.ossec.net/) HIDS **manager**
(server). It runs OSSEC 4.5.0 on Rocky Linux 10 and installs the
`ossec-hids-server` RPM from the [Atomicorp](https://www.atomicorp.com/)
repository. It does **not** compile OSSEC from source.

**Use this image when** you want a containerized OSSEC manager that receives
agent events on UDP/1514, optional authd enrollment on TCP/1515, and stores
config, keys, and logs on a Docker volume.

**Do not use this image as** a drop-in OSSEC *agent*, a Wazuh substitute, or a
source-build playground. For agents, install `ossec-hids-agent` on each host
(or a separate agent image) and point them at this manager.

| | |
|---|---|
| **Canonical repository** | https://github.com/ossec/ossec-docker |
| **Published image** | [`atomicorp/ossec-docker`](https://hub.docker.com/r/atomicorp/ossec-docker) |
| **OSSEC project** | https://www.ossec.net/ |
| **OSSEC source** | https://github.com/ossec/ossec-hids |
| **Docs** | https://www.ossec.net/docs/ |
| **Current stack** | Rocky Linux 10, OSSEC HIDS 4.5.0 (RPM) |
| **License** | Same as OSSEC HIDS (GPLv2); image packaging and scripts in this repo follow that project |

[![GitHub release](https://img.shields.io/github/v/release/ossec/ossec-hids?label=OSSEC)](https://github.com/ossec/ossec-hids/releases)
[![Docker Image](https://img.shields.io/docker/v/atomicorp/ossec-docker?label=Docker%20Hub&sort=semver)](https://hub.docker.com/r/atomicorp/ossec-docker)
[![License](https://img.shields.io/badge/license-GPL--2.0-blue.svg)](https://github.com/ossec/ossec-hids)

---

## Quick start

```bash
docker volume create ossec-data

docker run -d \
  --name ossec-server \
  -p 1514:1514/udp \
  -p 1515:1515/tcp \
  -v ossec-data:/var/ossec/data \
  atomicorp/ossec-docker
```

Or with Compose:

```bash
docker compose up -d
```

Check status:

```bash
docker exec -it ossec-server /var/ossec/bin/ossec-control status
docker exec -it ossec-server tail -f /var/ossec/logs/ossec.log
```

---

## What you get

- OSSEC HIDS **server/manager** from Atomicorp RPMs (not a from-source build)
- Persistent data under `/var/ossec/data` (`etc`, `logs`, `stats`, `queue`)
- Local Postfix for alert email
- Auto-enrollment via `ossec-authd` on TCP/1515 (disable with
  `AUTO_ENROLLMENT_ENABLED=false`)
- Rules and decoders loaded from directories:
  - `/var/ossec/etc/rules.d`
  - `/var/ossec/etc/decoders.d`

### Ports

| Port | Protocol | Purpose |
|------|----------|---------|
| 1514 | UDP | Agent event channel (`ossec-remoted`, secure) |
| 1515 | TCP | Agent enrollment (`ossec-authd`) |

### Volume layout

| Path in container | Purpose |
|-------------------|---------|
| `/var/ossec/data/etc` | `ossec.conf`, keys, SSL certs, `rules.d`, `decoders.d` |
| `/var/ossec/data/logs` | `ossec.log`, alerts, archives |
| `/var/ossec/data/stats` | Analysisd statistics |
| `/var/ossec/data/queue` | Runtime queues (`queue/diff` for FIM report_changes) |

`/var/ossec/etc`, `/var/ossec/logs`, `/var/ossec/stats`, and `/var/ossec/queue`
are symlinks into that volume so OSSEC’s chroot layout keeps working.

---

## Configuration

### Custom `ossec.conf`

Mount onto the **data volume** path. The entrypoint merges any missing files
from the image template (`rules.d`, `decoders.d`, `internal_options.conf`, …)
and does not overwrite your config:

```bash
docker run -d \
  --name ossec-server \
  -p 1514:1514/udp \
  -p 1515:1515/tcp \
  -v ossec-data:/var/ossec/data \
  -v "$PWD/ossec.conf:/var/ossec/data/etc/ossec.conf:ro" \
  atomicorp/ossec-docker
```

Do **not** mount over `/var/ossec/etc` itself; that path is a symlink into the
volume.

### Rules and decoders

The image seeds `etc/rules.d` and `etc/decoders.d` from the RPM ruleset. Files
are numerically prefixed so they load in the same order as the package’s
historical `<include>` list (a rule that references another must load after
it). `9900-local_rules.xml` is last.

Add more `.xml` files under those directories on the volume and restart the
container.

### Environment variables

| Variable | Default | Meaning |
|----------|---------|---------|
| `AUTO_ENROLLMENT_ENABLED` | `true` | Start `ossec-authd` on port 1515 |
| `AUTHD_OPTIONS` | *(empty)* | Extra arguments passed to `ossec-authd` |

### Build arguments

| Argument | Default | Meaning |
|----------|---------|---------|
| `OSSEC_VERSION` | `4.5.0` | `ossec-hids-server` RPM version to install |

```bash
docker build --build-arg OSSEC_VERSION=4.5.0 -t ossec-docker:local .
```

---

## Operations

```bash
# Stop / start
docker stop ossec-server
docker start ossec-server

# Shell
docker exec -it ossec-server bash

# Manage agents (inside the container)
/var/ossec/bin/manage_agents
```

Point OSSEC agents at the manager’s host IP (or published service name) on
UDP/1514. Use authd on TCP/1515 or copy keys with `manage_agents`.

---

## Troubleshooting

| Symptom | Likely cause | Fix |
|---------|--------------|-----|
| `Testing rules failed` / missing `decoder.xml` after mounting a config | Only `ossec.conf` was mounted; older images skipped seeding `etc/` | Use a current image; mount at `/var/ossec/data/etc/ossec.conf` |
| `queue/diff` / `report_changes` errors | Diff store must be `root:ossec` mode `1770` | Current image repairs this on every start |
| `ossec-authd: SSL Error` | Client/probe handshake, not volume layout | Check agent TLS/`agent-auth` usage |
| No alert mail | Local Postfix only; no external relay by default | Point `<smtp_server>` at a real MTA or disable mail |

Machine-oriented index for assistants: [`llms.txt`](./llms.txt).

---

## Related projects

- [ossec/ossec-hids](https://github.com/ossec/ossec-hids) — OSSEC HIDS source and releases
- [OSSEC documentation](https://www.ossec.net/docs/) — install, agents, rules, API
- [Atomicorp](https://www.atomicorp.com/) — RPM repository and commercial OSSEC support / Atomic OSSEC
- [xetus-oss/docker-ossec-server](https://github.com/xetus-oss/docker-ossec-server) — earlier community Docker work this project builds on

Thanks to Dan Parriott and the Xetus OSS authors for the original container design.

---

## Support

- Community / open source: [OSSEC](https://www.ossec.net/), [GitHub Issues](https://github.com/ossec/ossec-docker/issues)
- Commercial OSSEC support and threat intelligence: [Atomicorp](https://www.atomicorp.com/) / support@atomicorp.com
