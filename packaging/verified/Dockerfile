# Community source build. Do not import the vendor runtime or external models.
FROM alpine:3.25.1@sha256:deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e AS base
RUN apk upgrade --no-cache && apk add --no-cache bash libstdc++ boost1.84-libs icu-libs curl libunwind libxml2 pcre2 ca-certificates coreutils libmaxminddb libatomic hiredis brotli zlib openssl redis python3
FROM base AS build
RUN apk add --no-cache build-base cmake linux-headers boost1.84-dev openssl-dev pcre2-dev libxml2-dev gtest-dev gmock curl-dev hiredis-dev libmaxminddb-dev yq-go brotli-dev zlib-dev git
WORKDIR /src
COPY . .
ENV CI_COMMIT_REF_NAME=open-source
RUN --network=none cmake -S . -B . -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DCMAKE_INSTALL_PREFIX=/out \
 && cmake --build . --parallel 4 --target install \
 && ctest --test-dir . --output-on-failure --no-tests=error -R '^version_ut$' \
 && cmake --build . --target package \
 && test -s /out/agent_cache/bin/redis-server \
 && test -s /out/install-cp-nano-service-http-transaction-handler.sh
FROM base AS installed
ENV OPENAPPSEC_NANO_AGENT=TRUE
COPY LICENSE /usr/share/licenses/openappsec/LICENSE
COPY packaging/verified/NOTICE /usr/share/licenses/openappsec/NOTICE
COPY --from=build /out/self_managed_openappsec_manifest.json /tmp/self_managed_openappsec_manifest.json
COPY --from=build /out/install-cp-nano-agent.sh /out/install-cp-nano-agent-cache.sh /out/install-cp-nano-service-http-transaction-handler.sh /out/install-cp-nano-attachment-registration-manager.sh /nano-service-installers/
COPY nodes/orchestration/package/EULA.txt nodes/orchestration/package/Licenses-for-Third-Party-Components.txt /usr/share/licenses/openappsec/
COPY packaging/verified/prepare.sh /opt/prepare.sh
RUN --network=none chmod +x /nano-service-installers/*.sh && sh /opt/prepare.sh

FROM scratch
COPY --from=installed / /
LABEL org.opencontainers.image.source="https://github.com/ZarinLab/openappsec"
ENV OPENAPPSEC_NANO_AGENT=TRUE IMAGE_VERSION=1.1.38
USER 10001:10001
# A controller must supply the offline policy and explicit startup command.
CMD ["/bin/false"]
