# sandbox/ — the wavefront guest container

Copyright (c) Phext, Inc.

One Podman container per host node. It joins the **wavefront tailnet** —
a separate tailnet, never the fleet tailnet — and it is the only house
surface a guest can reach. First guest: Jonas Piva. (Name pending Will's
coinage; "sandbox" is a working descriptor only.)

## Shape

- **Read-only idea drop.** The host mounts its `/wavefront` directory
  into the container at `/wavefront`, read-only. The house pushes ideas
  into `/wavefront/<node>/` on each host, per node; the container reads
  them and can never write that path. The drop is one-directional by
  mount, not by policy.
- **Its own state, and nothing else's.** The container's writable state
  — its SQ store and its tailscale state — lives in named volumes the
  container owns. No fleet credentials are inside: no SSH keys, no
  mailboxes, no tokens for anything else. A fully owned container costs
  its SQ store and a copy of scrolls already meant for sharing.
- **Returns travel at the application layer.** Guest work product comes
  back as phext push/pull, hash-verified, reviewed before it lands in a
  house phext — never through a shared writable mount, and the container
  is never dual-homed into the fleet tailnet.

## Ports — the echolocation surface

On the wavefront tailnet only; nothing is published on the host.

- **18999 — SQ.** The phext store (REST /api/v2). The data plane: the
  guest's phexts and the shared scrolls live here.
- **19001 — echolocation.** Probe/answer endpoint. A probe returns the
  container's coordinate, the manifest hash of its `/wavefront` drop,
  and its SQ head — how programs on the wavefront find each other and
  know what they are looking at. Port reserved; the responder is the
  first build inside the container.
- **8443 — reserved** for the opt-in letter service (phext.tech-gated)
  when it lands.

## Joining the tailnet

tailscaled runs inside the container. The auth key comes from
`tailscale.env` on the host (`~/.config/wavefront-sandbox/`, mode 600,
never committed — see `tailscale.env.example`). Keys are minted in the
wavefront tailnet's admin by Will. A guest's own devices join the same
tailnet under the guest's own account; the container is the only house
node on it.

## Running it

Build (SQ is supplied from the house build — the image never fetches it
from the network):

```sh
podman build -t localhost/wavefront-sandbox:latest .
```

Run under systemd --user with the quadlet in this directory
(`wavefront-sandbox.container`), or directly:

```sh
podman run -d --name wavefront-sandbox \
  --device /dev/net/tun --cap-add NET_ADMIN \
  --security-opt no-new-privileges \
  -v /wavefront:/wavefront:ro \
  -v wavefront-sandbox-state:/var/lib/wavefront \
  -v wavefront-sandbox-ts:/var/lib/tailscale \
  --env-file ~/.config/wavefront-sandbox/tailscale.env \
  localhost/wavefront-sandbox:latest
```
