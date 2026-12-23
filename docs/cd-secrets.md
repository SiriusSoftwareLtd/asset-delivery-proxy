# Deploying

Deploys run from your machine:

```sh
pnpm ship          # checks, deploys and verifies the tip of origin/main
pnpm ship --check  # checks only, on any clean commit
```

`pnpm ship` stops if the working tree is dirty, Node is older than `.node-version`'s major version, or the commit is not the
tip of `origin/main`. It installs from the lockfile, runs the type check, Biome and coverage, checks `origin/main` again,
then deploys.

After the deploy it runs `pnpm verify:production` when `.env` (with `ROBLOX_API_KEY`) and the private fixture file exist.
Otherwise it only checks that `https://proxy.sirius.menu/health` answers. See
[Production verification](../README.md#production-verification).

## Cloudflare credentials

Sign in with `pnpm exec wrangler login`, or export `CLOUDFLARE_ACCOUNT_ID` (the account that owns the Worker) and
`CLOUDFLARE_API_TOKEN`.

Start the token from the **Edit Cloudflare Workers** template and limit it to that account and the `sirius.menu` zone. It
needs:

- Account: `Workers Scripts: Edit`, `Workers KV Storage: Edit`, `Account Settings: Read`
- Zone (`sirius.menu`): `Workers Routes: Edit`, for the `proxy.sirius.menu` custom domain
- User: `User Details: Read`, `Memberships: Read`

Add permissions only when `wrangler.jsonc` gains a resource that needs them. Do not use a global API key, do not commit the
token, and rotate it if it is exposed.
