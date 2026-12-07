#!/usr/bin/env bash
set -euo pipefail

[[ "${GITHUB_ACTIONS:-}" == true ]]
if ! command -v certutil >/dev/null; then
  sudo apt-get update -qq
  sudo apt-get install -y -qq libnss3-tools
fi

umask 077
work="$(mktemp -d "${RUNNER_TEMP:?}/reqviora-browser-tls.XXXXXX")"
openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj '/CN=REQVIORA isolated browser CA' \
  -addext 'basicConstraints=critical,CA:TRUE,pathlen:0' -addext 'keyUsage=critical,keyCertSign,cRLSign' \
  -keyout "$work/ca.key" -out "$work/ca.crt" 2>/dev/null
openssl req -new -newkey rsa:2048 -nodes -subj '/CN=127.0.0.1' \
  -addext 'subjectAltName=IP:127.0.0.1' -addext 'extendedKeyUsage=serverAuth' \
  -keyout "$work/server.key" -out "$work/server.csr" 2>/dev/null
openssl x509 -req -days 1 -in "$work/server.csr" -CA "$work/ca.crt" -CAkey "$work/ca.key" \
  -CAcreateserial -copy_extensions copy -out "$work/server.crt"
openssl verify -CAfile "$work/ca.crt" -verify_ip 127.0.0.1 "$work/server.crt"

password="$(openssl rand -hex 24)"
echo "::add-mask::$password"
openssl pkcs12 -export -in "$work/server.crt" -inkey "$work/server.key" \
  -certfile "$work/ca.crt" -out "$work/server.pfx" -passout "pass:$password"
trust_dir="$HOME/.pki/nssdb"
mkdir -p "$trust_dir"
if [[ ! -f "$trust_dir/cert9.db" ]]; then
  certutil -N --empty-password -d "sql:$trust_dir"
fi
certutil -A -d "sql:$trust_dir" -n 'REQVIORA isolated browser CA' -t 'C,,' -i "$work/ca.crt"

{
  echo "REQVIORA_BROWSER_TLS_DIR=$work"
  echo "ASPNETCORE_Kestrel__Certificates__Default__Path=$work/server.pfx"
  echo "ASPNETCORE_Kestrel__Certificates__Default__Password=$password"
} >> "${GITHUB_ENV:?}"
