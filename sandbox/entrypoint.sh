#!/bin/sh
# Wavefront sandbox entrypoint. Copyright (c) Phext, Inc.
set -e

# Join the wavefront tailnet. The auth key arrives via tailscale.env
# (host-side, mode 600, never committed). No subnet routes are accepted
# or advertised: this container is an endpoint, never a bridge.
tailscaled --state=/var/lib/tailscale/tailscaled.state \
           --socket=/run/tailscale/tailscaled.sock &
for i in $(seq 1 30); do
  [ -S /run/tailscale/tailscaled.sock ] && break
  sleep 0.5
done
tailscale --socket=/run/tailscale/tailscaled.sock up \
  --authkey="${TS_AUTHKEY:?TS_AUTHKEY unset — see tailscale.env.example}" \
  --hostname="wavefront-sandbox" \
  --accept-routes=false --advertise-routes= \
  --accept-dns=false

# Serve the guest phext store from the container's own state volume.
# /wavefront (the host's idea drop) is mounted read-only and is read,
# never served writable.
cd /var/lib/wavefront
exec sq host 18999
