#!/bin/bash
#
# Install the OSSEC community ruleset (ossec/ossec-rules) into etc/rules.d,
# etc/decoders.d, and etc/shared. Filenames already carry load-order prefixes.
#
set -euo pipefail

src=${OSSEC_RULES_SRC:?OSSEC_RULES_SRC must point at an ossec-rules tree}
rules=/var/ossec/etc/rules.d
decoders=/var/ossec/etc/decoders.d
shared=/var/ossec/etc/shared

install -d -m 0770 -o ossec -g ossec "$rules" "$decoders"
# Replace any RPM-seeded directory contents so only the community bundle loads.
rm -f "$rules"/*.xml "$decoders"/*.xml

shopt -s nullglob
for path in "$src"/rules.d/*.xml; do
  install -m 0640 -o root -g ossec "$path" "$rules/$(basename "$path")"
done
for path in "$src"/decoders.d/*.xml; do
  install -m 0640 -o root -g ossec "$path" "$decoders/$(basename "$path")"
done

# Rootcheck lists and CIS/ACSC policies from the same release.
install -d -m 0770 -o root -g ossec "$shared"
for path in "$src"/shared/*; do
  [ -f "$path" ] || continue
  install -m 0640 -o root -g ossec "$path" "$shared/$(basename "$path")"
done

# Also neutralize OSSEC XML variable traps: a bare "$)" in pcre2 is parsed as
# an unknown variable named ")". Rewrite end-anchors to PCRE2 \z.
# Tracked for upstream in ossec/ossec-rules (msauth + dovecot patterns).
python3 - <<'PY'
from pathlib import Path
for base in (Path("/var/ossec/etc/rules.d"), Path("/var/ossec/etc/decoders.d")):
    for path in base.glob("*.xml"):
        text = path.read_text(encoding="utf-8")
        fixed = text.replace("|$)", r"|\z)").replace(r"(\D|$)", r"(\D|\z)")
        if fixed != text:
            path.write_text(fixed, encoding="utf-8")
            print(f"patched XML $) traps in {path.name}")
PY

rule_count=$(find "$rules" -name '*.xml' | wc -l)
decoder_count=$(find "$decoders" -name '*.xml' | wc -l)
echo "Seeded ${rule_count} rules and ${decoder_count} decoders from ossec-rules"
