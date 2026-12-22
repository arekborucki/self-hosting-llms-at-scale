#!/bin/sh
# Writes api-keys-secret.yaml and keys.env with one random key per group.
# Both files hold secrets: they are in .gitignore and must not be committed.
set -e
OUT=api-keys-secret.yaml
ENV=keys.env
umask 077
: > "$ENV"
{
  echo "apiVersion: v1"
  echo "kind: Secret"
  echo "metadata:"
  echo "  name: meridian-api-keys"
  echo "  namespace: meridian"
  echo "stringData:"
  for g in employment litigation batch; do
    k=$(openssl rand -hex 24)
    echo "KEY_$(echo $g | tr a-z A-Z)=$k" >> "$ENV"
    echo "  $g: |"
    echo "    {\"key\": \"$k\", \"metadata\": {\"group\": \"$g\"}}"
  done
} > "$OUT"
echo "written: $OUT and $ENV"
