FROM rockylinux:10

LABEL org.opencontainers.image.title="OSSEC HIDS Server" \
      org.opencontainers.image.description="Official OSSEC HIDS manager (server) image: Rocky Linux 10, Atomicorp RPM install, agent UDP/1514 and authd TCP/1515" \
      org.opencontainers.image.url="https://hub.docker.com/r/atomicorp/ossec-docker" \
      org.opencontainers.image.documentation="https://github.com/ossec/ossec-docker/blob/master/README.md" \
      org.opencontainers.image.source="https://github.com/ossec/ossec-docker" \
      org.opencontainers.image.vendor="OSSEC" \
      org.opencontainers.image.licenses="GPL-2.0-only" \
      maintainer="Support <support@atomicorp.com>"

ARG OSSEC_VERSION=4.5.1
ARG OSSEC_RULES_VERSION=v4.0

COPY ossec.conf /usr/local/share/ossec-docker/ossec.conf
COPY default_agent /usr/local/share/ossec-docker/default_agent
COPY data_dirs.env /data_dirs.env
COPY init.sh /init.sh
COPY ossec-server.sh /ossec-server.sh
COPY seed-rules.sh /seed-rules.sh

RUN dnf -y upgrade && \
    dnf -y install curl postfix procps-ng tar gzip python3 && \
    systemd-tmpfiles --create /usr/lib/tmpfiles.d/postfix.conf && \
    curl -fsSL -o /tmp/atomic-release.rpm \
        https://updates.atomicorp.com/channels/atomic/rocky/10/x86_64/RPMS/atomic-release-latest.noarch.rpm && \
    rpm --import https://www.atomicorp.com/RPM-GPG-KEY.atomicorp.2026.txt && \
    dnf -y install /tmp/atomic-release.rpm && \
    rm -f /tmp/atomic-release.rpm && \
    dnf -y install "ossec-hids-server-${OSSEC_VERSION}" && \
    dnf clean all && \
    curl -fsSL -o /tmp/ossec-rules.tar.gz \
        "https://github.com/ossec/ossec-rules/archive/refs/tags/${OSSEC_RULES_VERSION}.tar.gz" && \
    mkdir -p /tmp/ossec-rules && \
    tar -xzf /tmp/ossec-rules.tar.gz -C /tmp/ossec-rules --strip-components=1 && \
    rm -f /tmp/ossec-rules.tar.gz && \
    install -m 0640 -o root -g ossec /usr/local/share/ossec-docker/ossec.conf /var/ossec/etc/ossec.conf && \
    install -m 0640 -o root -g ossec /usr/local/share/ossec-docker/default_agent /var/ossec/default_agent && \
    mkdir -p /var/ossec/stats/weekly-average \
             /var/ossec/stats/hourly-average \
             /var/ossec/stats/totals \
             /var/ossec/logs/archives \
             /var/ossec/logs/alerts \
             /var/ossec/logs/firewall \
             /var/ossec/queue/diff/local && \
    touch /var/ossec/logs/archives/archives.log \
          /var/ossec/logs/alerts/alerts.log \
          /var/ossec/logs/alerts/alerts.json \
          /var/ossec/logs/firewall/firewall.log && \
    chown -R ossec:ossec /var/ossec/stats /var/ossec/logs && \
    chown root:ossec /var/ossec/queue /var/ossec/queue/diff /var/ossec/queue/diff/local && \
    chmod 1770 /var/ossec/queue/diff && \
    chmod 750 /var/ossec/queue /var/ossec/queue/diff/local && \
    chmod 755 /ossec-server.sh /init.sh /seed-rules.sh && \
    OSSEC_RULES_SRC=/tmp/ossec-rules /seed-rules.sh && \
    rm -rf /seed-rules.sh /tmp/ossec-rules && \
    /init.sh && \
    rm -f /init.sh

VOLUME ["/var/ossec/data"]

EXPOSE 1514/udp 1515/tcp

ENTRYPOINT ["/ossec-server.sh"]
