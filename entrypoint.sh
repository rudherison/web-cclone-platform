#!/bin/sh
set -eu

if [ -f /run/secrets/webservice_password ]; then
    export DUPLICATI__WEBSERVICE_PASSWORD="$(cat /run/secrets/webservice_password)"
fi

exec "$@"
