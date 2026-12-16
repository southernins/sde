# 0001: Corporate CA cert is gitignored but required by the app image build

**Status:** Proposed - needs owner confirmation
**Related rules:** ENV-013

## Context

`containers/app/Dockerfile` copies `containers/app/zscaler-root-ca.crt` into the image and points npm and other tools at it (`NODE_EXTRA_CA_CERTS`, `REQUESTS_CA_BUNDLE`, `SSL_CERT_FILE`) so they trust the corporate proxy. The file is listed in `.gitignore`, so a fresh clone does not contain it and `docker compose build` fails at the `COPY` step.

## Decision

This is deliberate. The cert is not meant to be pushed to git. Each project adds it by hand after setup.

## Consequences

A fresh clone cannot build the app image until the cert is added. Committing the cert, removing the `COPY`, or making it conditional changes who can build and how.

## Do not change unless

The owner decides to distribute the cert another way (for example a build secret) and approves a spec change to ENV-013.
