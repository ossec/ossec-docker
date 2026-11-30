**Description**

OSSEC HIDS server 4.5.0 on Rocky Linux 10. The image installs the
`ossec-hids-server` RPM from the Atomicorp repository. It does not build
OSSEC from source.

Configuration, logs, and agent keys are stored on a volume at `/var/ossec/data`.
A local Postfix instance sends alert mail.

Rules and decoders are loaded from directories, not from a list of
`<include>` entries:

- `/var/ossec/etc/rules.d`
- `/var/ossec/etc/decoders.d`

The RPM ships the ruleset in `/var/ossec/rules` and `etc/decoder.xml`. The
image copies those into the directories above. Filenames are prefixed so they
load in the same order as the package's `ossec-server.conf`, because a rule
that references another rule has to be loaded after it. `9900-local_rules.xml`
is loaded last. Drop additional `.xml` files into those directories; they are
picked up on the next restart. Both directories are on the data volume, under
`etc/`.


**Launch:**

        docker run -d -p 1514:1514/udp -p 1515:1515/tcp --name ossec-server <image>


**Launch with a specified volume:**

        docker volume create ossec-data

        docker run -d -p 1514:1514/udp -p 1515:1515/tcp -v ossec-data:/var/ossec/data --name ossec-server ossec/ossec-docker


**Custom ossec.conf:**

Mount your config onto the data volume path. The bootstrap fills in any
missing files under `etc/` (rules.d, decoders.d, internal_options.conf, and
so on) and leaves your file alone:

        docker run -d -p 1514:1514/udp -p 1515:1515/tcp \
          -v ossec-data:/var/ossec/data \
          -v "$PWD/ossec.conf:/var/ossec/data/etc/ossec.conf:ro" \
          --name ossec-server ossec/ossec-docker

Do not mount over `/var/ossec/etc` itself; that path is a symlink into the
data volume.


**Stopping:**

        docker stop ossec-server

**Re-start:**

        docker start ossec-server

**Attach to running:**

        docker exec -it ossec-server bash

**About**

Atomicorp is your OSSEC expert which developed a set of tools and rules for managing and securing the OSSEC host intrusion detection system. Our Atomic Secured OSSEC secures your entire system and its applications and includes a cognitive self healing system that will automatically fix vulnerabilities and problems on the system before damage and intrusions can occur.

We provide comprehensive services and support for OSSEC. We can plan your enterprise monitoring strategy for deployment, configuration, optimization, and even training your team to work with the open source software.
Atomicorp is your comprehensive support team and we provide threat intelligence feeds for the OSSEC engine. For assistance with your OSSEC deployment contact us at OSSEC Help.


**Thanks:**

        Dan Parriott, too many things to list!

        Xetus OSS for the original OSSEC Docker project: https://github.com/xetus-oss/docker-ossec-server
