# cookarr deploy

`k8s.yaml` is applied by `.github/workflows/deploy.yml` on every push to
`main`. Two things are NOT in this repo on purpose and must exist in the
cluster already:

## 1. `ghcr-pull` (image pull secret)

Already present in the `cookarr` namespace (same pattern as other apps).

## 2. `cookarr-pg` (Postgres credentials)

A dedicated role + database were created on the shared CloudNativePG
cluster (`pg` in namespace `db`):

```
kubectl exec -n db pg-1 -- psql -U postgres -c \
  "CREATE ROLE cookarr LOGIN PASSWORD '<generated>';"
kubectl exec -n db pg-1 -- psql -U postgres -c \
  "CREATE DATABASE cookarr OWNER cookarr;"
```

...and the secret the Deployment reads via `secretKeyRef`:

```
kubectl create secret generic cookarr-pg -n cookarr \
  --from-literal=database-url="postgres://cookarr:<generated>@pg-rw.db.svc.cluster.local:5432/cookarr?sslmode=require"
```

If you're standing this up in a fresh cluster, run the above once before
the first `kubectl apply -f deploy/k8s.yaml`.

## CI deploy (GitHub Actions)

`.github/workflows/deploy.yml` needs these repo secrets (set under
Settings > Environments > `production`):

- `TS_OAUTH_CLIENT_ID` / `TS_OAUTH_SECRET` — a Tailscale OAuth client
  (tag `tag:ci`) so the runner can reach the cluster's API server, which
  only listens on the LAN/tailnet.
- `KUBECONFIG` — base64 of a kubeconfig pointed at the apiserver's
  Tailscale MagicDNS name, scoped at minimum to the `cookarr` namespace.

Until those are set, the `build-and-push` job still runs on every merge
to `main` and publishes `ghcr.io/2bitburrito/cookarr:latest` — only the
`deploy` job (the actual cluster rollout) will fail without them.
