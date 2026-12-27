#!/bin/sh
# Install our four locally compiled packages without network or registration.
set -eu
export registered_server=NGINX
cd /nano-service-installers
set -- ./*
test "$#" -eq 4
for file in ./install-*.sh; do "$file" --check; done
./install-cp-nano-agent.sh --install --container_mode --skip_registration --offline_mode --ignore all
./install-cp-nano-attachment-registration-manager.sh --install
./install-cp-nano-agent-cache.sh --install
./install-cp-nano-service-http-transaction-handler.sh --install
cd /etc/cp
test -x watchdog/cp-nano-watchdog
test -x HttpTransactionHandler/cp-nano-http-transaction-handler
test "$(cat conf/ignore-packages.txt)" = all
test ! -e conf/agent_details.json
echo 'fa59e952a0559376ba3b5a90211881a4b0bfd15f47dbb30101587c8365064e87  conf/waap/waap.data' | sha256sum -c -
mv orchestration/cp-nano-orchestration.cfg conf/orchestration.cfg
ln -s ../conf/orchestration.cfg orchestration/cp-nano-orchestration.cfg
mkdir /opt/seed
mv conf /opt/seed/offline
mv watchdog /opt/seed/watchdog
mkdir conf watchdog
# Keep the Alpine package manager as the source of library patches.
rm -f /etc/cp/bin/yq
cd /
rm -rf /nano-service-installers /var/log/nano_agent /tmp/* /opt/prepare.sh
mkdir -m 0700 /var/log/nano_agent
chgrp -Rh 10001 /etc/cp /opt/seed /usr/lib/cpnano
chmod -R g+rX /etc/cp /opt/seed /usr/lib/cpnano
