# K3S CLUSTER KNOWLEDGE BASE

## OVERVIEW

k3s NixOS modules plus Helmfile-managed self-hosted services, with DRBD/NFS storage and sops-backed secrets.

Score 8: >20 files, >70% configuration code, local configuration, and a Nix module boundary.

## WHERE TO LOOK

| Task | Location | Notes |
| --- | --- | --- |
| Change module composition | `default.nix` | Imports DRBD, NFS, and cluster modules. |
| Change k3s server/agent behavior | `cluster.nix` | Watch server vs agent branches and token file paths. |
| Change DRBD resources | `drbd.nix`, `cluster.nix` | Device names and mount lifecycle are coupled. |
| Change NFS exports | `nfs.nix` | Exports are broad and network-specific. |
| Add a Helm release | `helmfile.yaml`, `charts/<service>/` | Add `needs`, values, and secrets consistently. |
| Change Traefik | `traefik_values.yaml`, chart templates | Many releases depend on `traefik/traefik`. |
| Change cert-manager config | `charts/cert-manager-config/` | Uses chart-local secrets and must depend on cert-manager. |
| Work on service templates | `charts/AGENTS.md` | Local wrappers, split releases, and Hermes boundary. |

## CONVENTIONS

- Helmfile deployment ordering is explicit through `needs`, not file order.
- Sops files sit next to the consumer that references them.
- k3s systemd behavior in `cluster.nix` is operational code; small ordering changes can affect boot/recovery.
- The NFS provisioner selects `current-mode: primary` and exports through the cluster NFS endpoint.

## ANTI-PATTERNS

- Do not inline secret material in templates, values, docs, or final messages.
- Do not remove `needs: traefik/traefik` from ingress-backed services without replacing ingress ordering.
- Do not change DRBD primary/secondary or `--discard-my-data` flows without checking both host disks and mount points.

## COMMANDS

```bash
cd k3sCluster && helmfile lint
cd k3sCluster && helmfile diff
cd k3sCluster && helmfile sync
sudo nixos-rebuild test --flake .#kang-stay-gmk
```

## NOTES

- `helmfile.yaml` includes third-party repos plus many local charts.
- Helmfile lint/diff may require chart downloads and secret decryption; sync and rebuild test change live systems.
