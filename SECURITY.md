# Security Policy

## Supported versions

This repository packages the current OSSEC HIDS manager RPM from Atomicorp on
Rocky Linux 10. Security fixes for OSSEC itself land in upstream releases and
the RPM channel; rebuild or pull a newer image when a fixed version is
available.

## Reporting a vulnerability

- **OSSEC HIDS (engine, rules, agents):** follow the process on
  https://github.com/ossec/ossec-hids and https://www.ossec.net/
- **This Docker image / packaging scripts:** open a private report or issue at
  https://github.com/ossec/ossec-docker/security, or email
  support@atomicorp.com with enough detail to reproduce (no public PoC for
  unfixed issues).

Please do not open a public GitHub issue for unfixed vulnerabilities in either
the engine or this image.
