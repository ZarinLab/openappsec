#!/usr/bin/env bash
set -euo pipefail
image=${1:?local image required}
docker run --rm --network none --entrypoint sh "$image" -ec '
  test ! -e /cp-nano-agent
  test ! -e /advanced-model
  test ! -e /nano-service-installers
  test ! -e /opt/seed/hybrid
  test "$(id -u)" = 10001
  test -x /opt/seed/watchdog/cp-nano-watchdog
  test -x /etc/cp/HttpTransactionHandler/cp-nano-http-transaction-handler
  test -r /usr/share/licenses/openappsec/LICENSE
  test -r /usr/share/licenses/openappsec/NOTICE
  echo "fa59e952a0559376ba3b5a90211881a4b0bfd15f47dbb30101587c8365064e87  /opt/seed/offline/waap/waap.data" | sha256sum -c -
  for pin in "busybox>=1.38.0" "libssl3>=3.5.10" "libcrypto3>=3.5.10" "sqlite-libs>=3.54.1-r1"; do
    apk info --exists "$pin"
  done
  python3 -B -c "import sqlite3, ssl; print(sqlite3.sqlite_version,ssl.OPENSSL_VERSION)"
'
mkdir -p dist
docker image inspect -f '{{.Id}}' "$image" > dist/image-config-digest.txt
printf '%s\n' "${GITHUB_SHA:?}" > dist/revision.txt
trivy image --image-src docker --scanners vuln --format json -o dist/trivy.json "$image"
trivy image --image-src docker --format cyclonedx -o dist/sbom.cdx.json "$image"
jq -e 'any(.Results[]; .Type=="alpine") and
  all(.Results[].Vulnerabilities[]?; .Severity!="HIGH" and .Severity!="CRITICAL")' dist/trivy.json
jq -e --rawfile ids packaging/verified/advisories.txt '
  ($ids | split("\n") | map(select(length>0))) as $blocked |
  ($blocked|length)==8 and all(.Results[].Vulnerabilities[]?; .VulnerabilityID as $id | ($blocked|index($id))==null)' dist/trivy.json
