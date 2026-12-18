FROM mcr.microsoft.com/dotnet/sdk:10.0 AS core-build

WORKDIR /src
COPY web-cclone-core .
RUN dotnet publish Executables/Duplicati.Server/Duplicati.Server.csproj \
    --configuration Release \
    --output /out/server \
    --nologo

FROM oven/bun:1.4.5 AS ui-build

WORKDIR /src
COPY web-cclone-ui .
RUN bun install --frozen-lockfile \
    && bun run build:prod

FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS runtime

ENV DUPLICATI_HOME=/srv/cclone \
    DUPLICATI__WEBSERVICE_INTERFACE=any \
    DUPLICATI__WEBSERVICE_PORT=8200 \
    DUPLICATI__WEBSERVICE_DISABLE_HTTPS=true

RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /app /srv/cclone /srv/Backup \
    && chown 1000:1000 /app /srv/cclone /srv/Backup

WORKDIR /app
COPY --from=core-build /out/server ./
COPY --from=ui-build /src/dist/ngclient/browser ./webroot/ngclient/
COPY web-cclone-platform/entrypoint.sh /usr/local/bin/web-cclone-entrypoint

RUN chmod 0755 /usr/local/bin/web-cclone-entrypoint

USER 1000:1000
EXPOSE 8200

ENTRYPOINT ["/usr/local/bin/web-cclone-entrypoint"]
CMD ["./Duplicati.Server"]
