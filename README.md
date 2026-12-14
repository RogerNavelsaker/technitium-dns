# technitium-dns

Nix-built [Technitium DNS Server](https://technitium.com/dns/) OCI image published to `ghcr.io/rogernavelsaker/technitium-dns`.

## Usage (Podman)

```bash
podman run -d \
  --name technitium-dns \
  --restart unless-stopped \
  -p 53:53/tcp \
  -p 53:53/udp \
  -p 5380:5380/tcp \
  -v technitium-config:/config \
  ghcr.io/rogernavelsaker/technitium-dns:latest
```

Web UI is available on port `5380` (or `53443` for HTTPS).

## Local build

```bash
nix build .#image
podman load < result
```
