# Universal NPM Global Volume Manager

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Docker](https://img.shields.io/badge/Docker-Ready-blue.svg)](https://www.docker.com/)
[![Node.js](https://img.shields.io/badge/Node.js-18%2B-green.svg)](https://nodejs.org/)

A powerful, cross-project Docker volume management solution for global NPM packages that works seamlessly across different containers and projects.

## 🚀 Features

- **🌐 Universal**: Works with any Docker image and project type
- **📦 Flexible Package Management**: Support for command-line packages, file input (TXT, JSON, YAML)
- **🔧 Highly Customizable**: Configurable Docker images, volume names, user permissions
- **🌐 Registry Support**: Custom NPM registry configuration
- **💾 Cache Management**: Optional cache directory configuration
- **⚙️ Advanced Configuration**: Additional NPM config options
- **🔒 Error Handling**: Comprehensive validation and error recovery
- **📁 Configuration Sync**: Intelligent host-to-container configuration sync

## 📋 Prerequisites

- [Docker](https://www.docker.com/) installed and running
- [Node.js](https://nodejs.org/) (for local testing, optional)
- Basic understanding of Docker volumes and NPM

## 🛠️ Quick Start

### Basic Usage

```bash
# Clone the repository
git clone <repository-url>
cd npm-global-volume-manager

# Use defaults (node:18-alpine, standard packages)
./setup-global-npm-volume.sh

# Custom image and packages
./setup-global-npm-volume.sh --image node:20-alpine --packages "typescript prettier eslint"

# Custom volume naming
./setup-global-npm-volume.sh --volume-prefix myproject --packages "webpack vite"
```

### Package File Input

Create a package list file:

**packages.txt**:
```
typescript
prettier
eslint
@typescript-eslint/parser
```

**packages.json**:
```json
{
  "packages": [
    "typescript",
    "prettier",
    "eslint"
  ]
}
```

**packages.yaml**:
```yaml
packages:
  - typescript
  - prettier
  - eslint
```

Then use the file:
```bash
./setup-global-npm-volume.sh --packages-file packages.txt
./setup-global-npm-volume.sh --packages-file packages.json --package-format json
./setup-global-npm-volume.sh --packages-file packages.yaml --package-format yaml
```

## 📁 Project Structure

```
npm-global-volume-manager/
├── README.md                           # This file
├── setup-global-npm-volume.sh         # Main setup script
├── docs/
│   └── npm-global-volume-manager.md   # Detailed documentation
├── examples/
│   ├── docker-compose-examples.yml    # Docker Compose examples
│   ├── package-examples.json         # Package list examples
│   ├── package-examples.txt          # Package list examples
│   ├── frontend/                     # Frontend project examples
│   ├── backend/                      # Backend project examples
│   ├── monorepo/                     # Monorepo project examples
│   └── ci-cd/                        # CI/CD pipeline examples
└── scripts/                          # Helper scripts
```

## 🔧 Advanced Usage

### Custom Docker Configuration

```bash
# Custom Node.js version and user
./setup-global-npm-volume.sh \
  --image node:16-alpine \
  --user appuser \
  --uid 1001 \
  --gid 1001 \
  --packages "npm-check-updates"

# Custom registry and cache
./setup-global-npm-volume.sh \
  --registry https://registry.npmjs.org/ \
  --cache-dir /tmp/npm-cache \
  --packages "lodash axios"

# Private registry with authentication
./setup-global-npm-volume.sh \
  --registry https://private-registry.company.com/ \
  --npm-env "NPM_TOKEN=your-token" \
  --packages "@company/internal-package"
```

### Environment Variables

Set defaults via environment variables:

```bash
export NPM_GLOBAL_IMAGE="node:20-alpine"
export NPM_GLOBAL_VOLUME_PREFIX="mycompany"
export NPM_GLOBAL_PACKAGES="typescript prettier eslint"
export NPM_GLOBAL_REGISTRY="https://registry.npmjs.org/"
export NPM_GLOBAL_USER="appuser"
export NPM_GLOBAL_UID="1000"
export NPM_GLOBAL_GID="1000"

./setup-global-npm-volume.sh
```

### Advanced NPM Configuration

```bash
# Multiple NPM config options
./setup-global-npm-volume.sh \
  --npm-config "save-exact=true,progress=false,audit-level=moderate" \
  --packages "react react-dom"

# Disable cache and enable verbose output
./setup-global-npm-volume.sh \
  --no-cache \
  --verbose \
  --packages "webpack-dev-server"
```

### Configuration Sync

```bash
# Sync host configuration to container
./setup-global-npm-volume.sh \
  --sync-config \
  --packages "opencode-ai"

# Force reinitialize and sync
./setup-global-npm-volume.sh \
  --force \
  --sync-config \
  --packages "git-commit-id"
```

## 🐳 Docker Compose Integration

### Basic Example

```yaml
version: '3.8'

services:
  app:
    image: node:18-alpine
    volumes:
      - myproject_npm:/home/node/.npm-global
      - myproject_config:/home/node/.config
      - myproject_local:/home/node/.local
      - .:/app
    environment:
      - PATH=/home/node/.npm-global/bin:$PATH
      - NODE_ENV=development
    working_dir: /app
    command: sh -c "npm install && npm run dev"

volumes:
  myproject_npm:
    external: true
  myproject_config:
    external: true
  myproject_local:
    external: true
```

### Setup Commands

```bash
# 1. Create volumes and install packages
./setup-global-npm-volume.sh \
  --volume-prefix myproject \
  --packages "typescript nodemon pm2" \
  --sync-config

# 2. Start your application
docker-compose up -d

# 3. Use installed packages in container
docker-compose exec app typescript --version
docker-compose exec app pm2 list
```

For more detailed examples, see the [examples/](examples/) directory.

## 📚 Examples

### Frontend Project (React/Vue/Angular)

```bash
./setup-global-npm-volume.sh \
  --volume-prefix frontend \
  --image node:18-alpine \
  --packages-file examples/package-examples.txt \
  --sync-config
```

### Backend Project (Node.js)

```bash
./setup-global-npm-volume.sh \
  --volume-prefix backend \
  --image node:18-alpine \
  --packages "nodemon pm2 npm-check-updates" \
  --user nodeuser \
  --uid 1001
```

### Monorepo Project

```bash
# Shared tools volume
./setup-global-npm-volume.sh \
  --volume-prefix monorepo-tools \
  --packages "typescript eslint prettier lerna nx" \
  --sync-config

# Project-specific volumes
./setup-global-npm-volume.sh \
  --volume-prefix monorepo-frontend \
  --packages "vite @vitejs/plugin-react" \
  --npm-volume monorepo_frontend_npm

./setup-global-npm-volume.sh \
  --volume-prefix monorepo-backend \
  --packages "nodemon ts-node" \
  --npm-volume monorepo_backend_npm
```

## 🔍 Troubleshooting

### Common Issues

1. **Permission Denied**
   ```bash
   # Fix with correct user permissions
   ./setup-global-npm-volume.sh --user node --uid 1000 --gid 1000
   ```

2. **Package Installation Fails**
   ```bash
   # Enable verbose output to see detailed errors
   ./setup-global-npm-volume.sh --verbose --packages "problematic-package"
   ```

3. **Volume Already Exists**
   ```bash
   # Force reinitialization
   ./setup-global-npm-volume.sh --force --packages "your-packages"
   ```

4. **Registry Issues**
   ```bash
   # Test registry access first
   ./setup-global-npm-volume.sh \
     --registry https://registry.npmjs.org/ \
     --packages "npm" \
     --verbose
   ```

### Debug Commands

```bash
# Check volume contents
docker run --rm -v myproject_npm:/data alpine ls -la /data

# Test package installation
docker run --rm \
  -v myproject_npm:/home/node/.npm-global \
  -v myproject_config:/home/node/.config \
  -e PATH=/home/node/.npm-global/bin:$PATH \
  node:18-alpine \
  typescript --version

# Check npm configuration
docker run --rm \
  -v myproject_config:/home/node/.config \
  node:18-alpine \
  npm config list
```

## 📖 Documentation

For detailed documentation, see [docs/npm-global-volume-manager.md](docs/npm-global-volume-manager.md).

## 🤝 Contributing

This script is designed to be extensible. Common enhancements:

1. **Add new package formats** (CSV, XML)
2. **Support additional package managers** (yarn, pnpm)
3. **Add volume backup/restore functionality**
4. **Implement package version pinning**
5. **Add health checks and monitoring**

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Built with ❤️ for the Docker and Node.js community
- Inspired by the need for consistent development environments across projects
- Designed to simplify global npm package management in containerized workflows

---

**Note**: This script is provided as-is for educational and development purposes. Always test in your environment before using in production.