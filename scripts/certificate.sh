#!/bin/bash
# Run once: makes the certificate that keeps the screen permission between builds.
set -euo pipefail

identity="Bitemark Local"

identities="$(/usr/bin/security find-identity -p codesigning)"
if [[ "$identities" == *"\"$identity\""* ]]; then
    echo "The certificate \"$identity\" already exists."
    exit 0
fi

echo "This makes a self signed code signing certificate \"$identity\", valid for 10 years, and imports it in your login keychain."
echo "macOS may ask for the password of the keychain now and at the first signature: \"Always allow\" stops it."

# Quoted and indented in the output of security.
keychain="$(/usr/bin/security login-keychain | /usr/bin/sed -e 's/^[[:space:]]*"//' -e 's/"[[:space:]]*$//')"

umask 077
tmp="$(/usr/bin/mktemp -d "${TMPDIR:-/tmp}/bitemark-cert.XXXXXX")"
trap '/bin/rm -rf "$tmp"' EXIT

/bin/cat > "$tmp/openssl.cnf" <<CONFIG
[req]
distinguished_name = name
x509_extensions = signing
prompt = no

[name]
CN = $identity

[signing]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
CONFIG

# An empty password may not import.
password="$(/usr/bin/openssl rand -hex 24)"

/usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -config "$tmp/openssl.cnf" \
    -keyout "$tmp/key.pem" -out "$tmp/cert.pem"
BITEMARK_P12="$password" /usr/bin/openssl pkcs12 -export -name "$identity" \
    -inkey "$tmp/key.pem" -in "$tmp/cert.pem" -out "$tmp/identity.p12" -passout env:BITEMARK_P12
/usr/bin/security import "$tmp/identity.p12" -k "$keychain" -P "$password" -T /usr/bin/codesign

echo "Done. scripts/app.sh now signs with \"$identity\"."
