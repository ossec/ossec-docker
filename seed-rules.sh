#!/bin/bash
#
# The ossec-hids-server RPM ships the ruleset in /var/ossec/rules and a single
# etc/decoder.xml, and its ossec-server.conf names each rule file with <include>.
# 4.5.0 also loads etc/rules.d and etc/decoders.d. Those directories are read in
# filename order, and a rule that references another must be loaded after it, so
# the package include order is preserved with a numeric prefix. Rules shipped in
# the RPM but not named by that include list follow, and local_rules.xml is last.
#
set -euo pipefail

src=/var/ossec/rules
rules=/var/ossec/etc/rules.d
decoders=/var/ossec/etc/decoders.d

ordered=(
  rules_config.xml
  pam_rules.xml
  sshd_rules.xml
  telnetd_rules.xml
  syslog_rules.xml
  arpwatch_rules.xml
  symantec-av_rules.xml
  symantec-ws_rules.xml
  pix_rules.xml
  named_rules.xml
  smbd_rules.xml
  vsftpd_rules.xml
  pure-ftpd_rules.xml
  proftpd_rules.xml
  ms_ftpd_rules.xml
  ftpd_rules.xml
  hordeimp_rules.xml
  roundcube_rules.xml
  wordpress_rules.xml
  cimserver_rules.xml
  vpopmail_rules.xml
  vmpop3d_rules.xml
  courier_rules.xml
  web_rules.xml
  web_appsec_rules.xml
  apache_rules.xml
  nginx_rules.xml
  php_rules.xml
  mysql_rules.xml
  postgresql_rules.xml
  ids_rules.xml
  squid_rules.xml
  firewall_rules.xml
  apparmor_rules.xml
  cisco-ios_rules.xml
  netscreenfw_rules.xml
  sonicwall_rules.xml
  postfix_rules.xml
  sendmail_rules.xml
  imapd_rules.xml
  mailscanner_rules.xml
  dovecot_rules.xml
  ms-exchange_rules.xml
  racoon_rules.xml
  vpn_concentrator_rules.xml
  spamd_rules.xml
  msauth_rules.xml
  mcafee_av_rules.xml
  trend-osce_rules.xml
  ms-se_rules.xml
  zeus_rules.xml
  solaris_bsm_rules.xml
  vmware_rules.xml
  ms_dhcp_rules.xml
  asterisk_rules.xml
  ossec_rules.xml
  attack_rules.xml
  openbsd_rules.xml
  clam_av_rules.xml
  dropbear_rules.xml
  sysmon_rules.xml
  opensmtpd_rules.xml
  exim_rules.xml
  openbsd-dhcpd_rules.xml
  dnsmasq_rules.xml
)

install -d -m 0770 -o ossec -g ossec "$rules" "$decoders"
install -m 0640 -o root -g ossec /var/ossec/etc/decoder.xml "$decoders/decoder.xml"

n=100
for file in "${ordered[@]}"; do
  install -m 0640 -o root -g ossec "$src/$file" "$(printf '%s/%04d-%s' "$rules" "$n" "$file")"
  n=$((n + 10))
done

n=8000
for path in "$src"/*.xml; do
  file=$(basename "$path")
  if [ "$file" = "local_rules.xml" ]; then
    continue
  fi
  skip=0
  for ordered_file in "${ordered[@]}"; do
    if [ "$file" = "$ordered_file" ]; then
      skip=1
      break
    fi
  done
  if [ "$skip" -eq 1 ]; then
    continue
  fi
  install -m 0640 -o root -g ossec "$path" "$(printf '%s/%04d-%s' "$rules" "$n" "$file")"
  n=$((n + 10))
done

install -m 0640 -o root -g ossec "$src/local_rules.xml" "$rules/9900-local_rules.xml"
