#!/bin/bash

#
# OSSEC container bootstrap. See the README for information of the environment
# variables expected by this script.
#
FIRST_TIME_INSTALLATION=false
DATA_PATH=/var/ossec/data

#
# Seed a data directory from its image template. A bind-mounted ossec.conf
# makes Docker create data/etc early with only that file present
# (ossec/ossec-docker#1). Always merge missing template files; never clobber
# what the user already put there.
#
seed_data_dir() {
	local ossecdir=$1
	local dest="${DATA_PATH}/${ossecdir}"
	local template="/var/ossec/${ossecdir}-template"

	if [ ! -e "${dest}" ]; then
		echo "Installing ${ossecdir}"
		mkdir -p "${dest}"
		cp -a "${template}/." "${dest}/"
		FIRST_TIME_INSTALLATION=true
	else
		# Fill gaps left by a partial mount (for example only ossec.conf).
		cp -an "${template}/." "${dest}/" 2>/dev/null || true
	fi
}

DATA_DIRS="etc logs stats queue"
for ossecdir in $DATA_DIRS; do
	seed_data_dir "${ossecdir}"
done


if [ ! -f ${DATA_PATH}/etc/sslmanager.key ]; then
	openssl genrsa -out ${DATA_PATH}/etc/sslmanager.key 4096
	openssl req -new -x509 -key ${DATA_PATH}/etc/sslmanager.key -out ${DATA_PATH}/etc/sslmanager.cert -days 3650 -subj /CN=${HOSTNAME}/
fi

#
# Check for the process_list file. If this file is missing, it doesn't
# count as a first time installation
#
touch ${DATA_PATH}/process_list
chgrp ossec ${DATA_PATH}/process_list
chmod g+rw ${DATA_PATH}/process_list

#
# After chroot, analysisd writes /logs and /stats. syscheckd's report_changes
# store is /queue/diff and must stay root-owned with the sticky bit: a blanket
# group-write chmod on queue breaks that check (ossec/ossec-docker#5).
#
chown -R ossec:ossec "${DATA_PATH}/logs" "${DATA_PATH}/stats"
chmod -R g+rwX "${DATA_PATH}/logs" "${DATA_PATH}/stats"
mkdir -p "${DATA_PATH}/queue/diff/local"
chown root:ossec "${DATA_PATH}/queue" "${DATA_PATH}/queue/diff" "${DATA_PATH}/queue/diff/local"
chmod 750 "${DATA_PATH}/queue"
chmod 1770 "${DATA_PATH}/queue/diff"
chmod 750 "${DATA_PATH}/queue/diff/local"

# A bind-mounted etc/ may be root-only; keep the manager able to read it.
chgrp -R ossec "${DATA_PATH}/etc" 2>/dev/null || true
chmod -R g+rX "${DATA_PATH}/etc" 2>/dev/null || true

#
# If this is a first time installation, then do the
# special configuration steps.
#
AUTO_ENROLLMENT_ENABLED=${AUTO_ENROLLMENT_ENABLED:-true}


function ossec_shutdown(){
  /var/ossec/bin/ossec-control stop;
  if [ $AUTO_ENROLLMENT_ENABLED == true ]
  then
     kill $AUTHD_PID
  fi
}

# Trap exit signals and do a proper shutdown
trap "ossec_shutdown; exit" SIGINT SIGTERM

#
# Startup the services
#
if [ $AUTO_ENROLLMENT_ENABLED == true ]; then
  echo "Starting ossec-authd..."
  /var/ossec/bin/ossec-authd -p 1515 -g ossec $AUTHD_OPTIONS >/dev/null 2>&1 &
  AUTHD_PID=$!
fi
sleep 15 # give ossec a reasonable amount of time to start before checking status
LAST_OK_DATE=`date +%s`

# Add a dummy agent so remoted can start
if [ ! -s /var/ossec/etc/client.keys ] ; then
	/var/ossec/bin/manage_agents -f /var/ossec/default_agent
fi

# Start services
/usr/sbin/postfix start
/var/ossec/bin/ossec-control start

# Return startup events to console
tail -f /var/ossec/logs/ossec.log
