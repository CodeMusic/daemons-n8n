# daemons-n8n: n8n at one fixed version, with the nodes in nodes/ (the user, 2026-11-29: "Fork it, nodes first").
#
# The version is this FROM line and nothing else. Upgrading is: merge the new upstream tag into CodeMusic/n8n's
# codemusic branch, change this line to the same version, run deploy/rehearse.sh, then switch (README.md).
#
# Our nodes go OUTSIDE ~/.n8n. That folder is the n8n_data volume, which hides anything an image puts there, so the
# old image's copy of the Redmine node never reached a running n8n. n8n finds these through N8N_CUSTOM_EXTENSIONS,
# which the compose file sets to include /opt/daemons-n8n/custom.
FROM docker.n8n.io/n8nio/n8n:2.16.1

COPY --chown=node:node nodes/ /opt/daemons-n8n/custom/
COPY --chown=node:node REVISION /opt/daemons-n8n/REVISION
LABEL ca.codemusic.daemons-n8n="nodes first: CodeMusic/daemons-n8n over n8n 2.16.1"
