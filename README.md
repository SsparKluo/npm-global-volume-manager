Universal NPM Global Volume Manager

Description
A small set of scripts and examples to create and manage Docker volumes for shared, global npm packages and related configuration. The scripts are intended to make global npm tooling available to multiple containers or projects without installing packages inside each container image.

Quick overview
- Primary scripts:
  - setup-global-npm-volume.sh — create Docker volumes and install global npm packages into them.
  - setup-container-npm-env.sh — configure container runtime environment (PATH and directories) so containers use the shared volumes.
- Typical use cases:
  - Share commonly used CLI tools (TypeScript, Prettier, ESLint, etc.) across containers.
  - Keep global tools in external Docker volumes to avoid rebuilding images.
  - Provide consistent developer tooling across projects and CI.

Getting started

1) Create the global volumes and install packages (default)

```bash
./setup-global-npm-volume.sh
```

2) Custom image and packages

```bash
./setup-global-npm-volume.sh --image node:20-alpine --packages "typescript prettier eslint"
```

3) Use a package list file

```bash
./setup-global-npm-volume.sh --packages-file packages.txt
```

Using the volumes in containers

docker-compose example

```yaml
version: '3.8'
services:
  your-app:
    image: node:18-alpine
    volumes:
      - npm_global_npm:/home/node/.npm-global
      - npm_global_config:/home/node/.config
      - npm_global_local:/home/node/.local
    environment:
      - PATH=/home/node/.npm-global/bin:$PATH
    working_dir: /app
    command: sh -c "setup-container-npm-env.sh && your-command"

volumes:
  npm_global_npm:
    external: true
  npm_global_config:
    external: true
  npm_global_local:
    external: true
```

docker run example

```bash
docker run --rm \
  -v npm_global_npm:/home/node/.npm-global \
  -v npm_global_config:/home/node/.config \
  -v npm_global_local:/home/node/.local \
  -e PATH=/home/node/.npm-global/bin:$PATH \
  node:18-alpine \
  sh -c "setup-container-npm-env.sh && your-command"
```

Dockerfile example

```dockerfile
FROM node:18-alpine
COPY setup-container-npm-env.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/setup-container-npm-env.sh

ENV NPM_GLOBAL_DIR=/home/node/.npm-global
ENV PATH=$NPM_GLOBAL_DIR/bin:$PATH

CMD ["sh", "-c", "setup-container-npm-env.sh && your-command"]
```

Environment variables (defaults)
- NPM_GLOBAL_IMAGE — default base image used by installer (e.g. node:18-alpine)
- NPM_GLOBAL_VOLUME_PREFIX — prefix used for volume names
- NPM_GLOBAL_PACKAGES — default package list to install
- NPM_GLOBAL_REGISTRY — npm registry URL
- NPM_GLOBAL_USER, NPM_GLOBAL_UID, NPM_GLOBAL_GID — user configuration used inside containers

Advanced usage
- Use --sync-config to copy host npm config into the shared config volume.
- Use --force to reinitialize an existing volume.
- Pass --npm-config to provide additional npm config options during installation.

Troubleshooting
- Permission issues: ensure container user owns the volume contents or run chown in a helper container:

```bash
docker run --rm -v npm_global_npm:/data alpine sh -c "chown -R 1000:1000 /data"
```
- Package install failures: rerun installer with --verbose for more details.
- Volume already exists: rerun with --force to reinitialize.

Project structure
- setup-global-npm-volume.sh       # Main setup script (create volumes + install global packages)
- setup-container-npm-env.sh      # Script to configure container runtime environment
- docs/                           # Detailed documentation and examples
- examples/                        # docker-compose and project examples
- README.md                        # This file

Contributing
- Suggestions for improvement: support additional package list formats (CSV, XML), support other package managers (yarn, pnpm), add backup/restore for volumes, and add version pinning for packages.
- If you submit changes, please include examples and tests where applicable.

License
This project is licensed under the MIT License. See LICENSE for details.
