#!/bin/sh
# Wavefront sandbox entrypoint. Copyright (c) Phext, Inc.
set -e

# tailscaled always runs. The join happens only when a real auth key
# is present: the wavefront tailnet is minted by Will, and until he
# provides a key this container serves SQ with tailscaled up and
# logged out. No subnet routes are accepted or advertised either way:
# this container is an endpoint, never a bridge.
tailscaled --state=/var/lib/tailscale/tailscaled.state \
           --socket=/run/tailscale/tailscaled.sock &
for i in $(seq 1 30); do
  [ -S /run/tailscale/tailscaled.sock ] && break
  sleep 0.5
done

# Tailnet hostname: WF_HOSTNAME wins; else derive from the node's own
# drop directory when /wavefront holds exactly one; else the generic
# name. Each host's sandbox must join under its own name.
if [ -n "${WF_HOSTNAME:-}" ]; then
  TS_HOSTNAME="$WF_HOSTNAME"
elif [ "$(ls /wavefront 2>/dev/null | wc -l)" = "1" ]; then
  TS_HOSTNAME="wavefront-$(ls /wavefront)"
else
  TS_HOSTNAME="wavefront-sandbox"
fi

if [ -n "${TS_AUTHKEY:-}" ] && [ "${TS_AUTHKEY}" != "tskey-auth-REPLACE-ME" ]; then
  tailscale --socket=/run/tailscale/tailscaled.sock up \
    --authkey="${TS_AUTHKEY}" \
    --hostname="${TS_HOSTNAME}" \
    --accept-routes=false --advertise-routes= \
    --accept-dns=false
else
  echo "tailscale join pending: no auth key" >&2
fi

# Serve the guest phext store from the container's own state volume.
# /wavefront (the host's idea drop) is mounted read-only and is read,
# never served writable.
cd /var/lib/wavefront
exec sq host 18999
