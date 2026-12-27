#!/usr/bin/env bash
set -euo pipefail
image=${1:?local image required}
docker run --rm --network none --entrypoint sh "$image" -ec '
  test -x /cp-nano-agent
  bash -n /entry.sh
  for name in agent agent-cache service-http-transaction-handler attachment-registration-manager; do
    test -x "/nano-service-installers/install-cp-nano-$name.sh"
  done
  for pin in "busybox>=1.38.0" "libssl3>=3.5.10" "libcrypto3>=3.5.10" "sqlite-libs>=3.54.1-r1"; do
    apk info --exists "$pin"
  done
  python3 -B -c "import sqlite3, ssl; print(sqlite3.sqlite_version,ssl.OPENSSL_VERSION)"
'
mkdir -p dist
trivy image --image-src docker --scanners vuln --format json -o dist/trivy.json "$image"
trivy image --image-src docker --format cyclonedx -o dist/sbom.cdx.json "$image"
jq -e 'any(.Results[]; .Type=="alpine") and
  all(.Results[].Vulnerabilities[]?; .Severity!="HIGH" and .Severity!="CRITICAL")' dist/trivy.json
jq -e --rawfile ids packaging/verified/advisories.txt '
  ($ids | split("\n") | map(select(length>0))) as $blocked |
  ($blocked|length)==8 and all(.Results[].Vulnerabilities[]?; .VulnerabilityID as $id | ($blocked|index($id))==null)' dist/trivy.json
