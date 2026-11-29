# daemons-n8n

The nodes and the build for the n8n behind DAEMONS: the game's AI endpoints (`daemon/health`, `daemon/look`,
`daemon/sprite`, `daemon/voice`), the companion's talk, and the backends of the Redmine fork's plugins. That n8n is
[CodeMusic/n8n](https://github.com/CodeMusic/n8n), a fork of [n8n](https://github.com/n8n-io/n8n) kept close to
upstream.

**Nodes first.** It works the way [daemons-redmine](https://github.com/CodeMusic/daemons-redmine) does for the
Redmine fork, where plugins come first. Our features are n8n nodes in this repository, and the fork's own code changes
only where a node cannot reach, each such change small and noted. The fork carries no change yet, so the image is n8n's
own official image at the same version, with our nodes added.

## Layout

```
Dockerfile           n8n at one fixed version (its FROM line), with nodes/ added
nodes/<package>/     one folder per node package, compiled (*.node.js, *.credentials.js), each with its licence
deploy/src.sh        puts a committed revision into a folder for the server's image to build from
deploy/rehearse.sh   tries the image on a copy of the live data, with no network, then removes what it made
```

| Node | What it is |
|---|---|
| `nodes/redmine` | Redmine's issues, projects and users ([NOTICE](nodes/redmine/NOTICE.md): a third-party node, MIT) |

The workflows are not kept here. The game's are in the DAEMONS repository (`ai/n8n/`) and the companion's are in
daemons-companion (`seer/n8n/`). Each is kept beside the code that calls it.

## The fork

CodeMusic/n8n, branch **`codemusic`**, is exactly upstream's tag `n8n@2.16.1`. To upgrade:

1. Merge the new tag into the fork: `git fetch upstream tag n8n@X` and `git merge n8n@X` on `codemusic`, then push.
2. Change the Dockerfile's `FROM` to the same version.
3. Run `deploy/rehearse.sh` on the server (below).
4. Switch.

The fork does not change the build until it carries a change of ours. When it does, the image will be built from the
fork itself. n8n is compiled TypeScript, so its code cannot be laid over the official image the way the Redmine fork's
Ruby is.

## On the house's server

The n8n service in `~/musai-services/docker-compose.yaml` builds from `./n8n/daemons-n8n-src` and sets
`N8N_CUSTOM_EXTENSIONS` to include `/opt/daemons-n8n/custom`. Our nodes live there, outside `~/.n8n`. That folder is
the `n8n_data` volume, and the volume hides anything an image puts inside it.

```sh
cd ~/Projects/daemons-n8n && git pull
deploy/rehearse.sh                                        # a copy of the live data, no network: must say PASSED
docker tag musai-services-n8n:latest musai-services-n8n:before-$(date +%Y%m%d)    # the way back
deploy/src.sh ~/musai-services/n8n/daemons-n8n-src
cd ~/musai-services && docker compose build n8n && docker compose up -d --no-deps n8n
```

**To go back**: `docker tag musai-services-n8n:before-<date> musai-services-n8n:latest`, then
`docker compose up -d --no-deps --no-build n8n`.

## Licences

n8n is published under its [Sustainable Use License](https://github.com/n8n-io/n8n/blob/master/LICENSE.md), which is
not an open-source licence. It lets us run and change n8n for our own use and share the fork free of charge, but not
sell it or offer it to others as a hosted service. Its `.ee.` parts need an n8n enterprise licence. The fork keeps
n8n's licence unchanged.

This repository's own code is MIT (`LICENSE`), and each vendored node keeps its own licence beside it.

## Rules

- **Nothing personal** goes in this repository, and no key, password or shared secret. Credentials live in n8n's
  own encrypted store, never in a node or a workflow file.
- Every change to the live n8n is rehearsed first with `deploy/rehearse.sh`. Remove only what you made, and never
  prune.
- DAEMONS is said DAY-mons. Anything handed to a voice says it that way.
