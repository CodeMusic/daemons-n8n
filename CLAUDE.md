# daemons-n8n -- working agreement

The nodes and the build for CodeMusic/n8n, a fork of n8n kept near upstream (the user, 2026-11-29: "Fork it, nodes
first", the same shape as daemons-redmine). The design, tickets and rules live in the DAEMONS repo; read its
CLAUDE.md before writing code here.

- **Nodes first**: a feature is a node package under `nodes/<package>/`. Touch the fork's own code only when a node
  cannot reach, and say why in the ticket.
- **Public repo: nothing personal, no key, no shared secret.** The house's own automations stay on the server.
- The version lives in one place, the Dockerfile's `FROM`, and matches the fork's `codemusic` branch.
- The live n8n is roverbyteseer's `~/musai-services` (container `n8n`, volume `musai-services_n8n_data`). Rehearse
  every change with `deploy/rehearse.sh`. It runs on a copy of the volume with no network, so a workflow that fires
  there reaches nothing. Remove only your own containers and volumes, and never prune.
- Our nodes load from `/opt/daemons-n8n/custom` through `N8N_CUSTOM_EXTENSIONS`, never from `~/.n8n/custom`, which
  sits inside the volume and so hides anything an image puts there.
- DAEMONS is said DAY-mons: never write the frightening word it is taken for.
