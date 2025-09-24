# Examples Usage Guide

This directory contains various examples for using the Universal NPM Global Volume Manager across different project types.

## 📁 Directory Structure

```
examples/
├── docker-compose-examples.yml    # General Docker Compose examples
├── package-examples.json          # JSON package list examples
├── package-examples.txt           # TXT package list examples
├── frontend/                      # Frontend project examples
│   ├── docker-compose.yml
│   └── packages.txt
├── backend/                       # Backend project examples
│   ├── docker-compose.yml
│   └── packages.txt
├── monorepo/                      # Monorepo project examples
│   ├── docker-compose.yml
│   ├── tools.txt
│   ├── frontend.txt
│   └── backend.txt
└── ci-cd/                         # CI/CD pipeline examples
    ├── docker-compose.yml
    └── packages.txt
```

## 🚀 Quick Start Examples

### 1. Frontend Project (React/Vue/Angular)

```bash
# Setup volumes and packages
./setup-global-npm-volume.sh \
  --volume-prefix frontend \
  --packages-file examples/frontend/packages.txt \
  --sync-config

# Start the development environment
cd examples/frontend
docker-compose up -d

# Access your app at http://localhost:3000
```

### 2. Backend Project (Node.js/Express)

```bash
# Setup volumes and packages
./setup-global-npm-volume.sh \
  --volume-prefix backend \
  --packages-file examples/backend/packages.txt \
  --sync-config

# Start the development environment
cd examples/backend
docker-compose up -d

# Access your API at http://localhost:8000
```

### 3. Monorepo Project

```bash
# Setup shared tools
./setup-global-npm-volume.sh \
  --volume-prefix monorepo-tools \
  --packages-file examples/monorepo/tools.txt \
  --sync-config

# Setup frontend-specific packages
./setup-global-npm-volume.sh \
  --volume-prefix monorepo-frontend \
  --packages-file examples/monorepo/frontend.txt

# Setup backend-specific packages
./setup-global-npm-volume.sh \
  --volume-prefix monorepo-backend \
  --packages-file examples/monorepo/backend.txt

# Start the development environment
cd examples/monorepo
docker-compose up -d
```

### 4. CI/CD Pipeline

```bash
# Setup CI/CD volumes and packages
./setup-global-npm-volume.sh \
  --volume-prefix ci-cd \
  --packages-file examples/ci-cd/packages.txt

# Run different pipeline stages
cd examples/ci-cd

# Build stage
docker-compose --profile build up builder

# Test stage
docker-compose --profile test up tester

# Lint stage
docker-compose --profile lint up linter

# Security scan stage
docker-compose --profile security up security
```

## 📋 Package Lists

### Frontend Development Packages
- `typescript` - TypeScript compiler
- `@typescript-eslint/parser` - TypeScript parser for ESLint
- `@typescript-eslint/eslint-plugin` - TypeScript ESLint plugin
- `prettier` - Code formatter
- `eslint-config-prettier` - ESLint config for Prettier
- `vite` - Next generation frontend tooling
- `@vitejs/plugin-react` - Vite React plugin
- `tailwindcss` - Utility-first CSS framework
- `postcss` - CSS transformation tool
- `autoprefixer` - PostCSS plugin for autoprefixing

### Backend Development Packages
- `nodemon` - Monitor for changes and restart server
- `pm2` - Production process manager
- `npm-check-updates` - Find and update package dependencies
- `ts-node` - TypeScript execution environment
- `@types/node` - TypeScript definitions for Node.js
- `jest` - JavaScript testing framework
- `supertest` - HTTP assertion library
- `dotenv` - Environment variable management
- `cross-env` - Cross-platform environment variables

### Monorepo Shared Tools
- `typescript` - TypeScript compiler
- `eslint` - JavaScript linter
- `prettier` - Code formatter
- `lerna` - Tool for managing JavaScript projects with multiple packages
- `nx` - Smart, fast and extensible build system
- `husky` - Git hooks made easy
- `commitizen` - Commit message formatter
- `@commitlint/cli` - Lint commit messages
- `@commitlint/config-conventional` - Conventional commit config

### CI/CD Pipeline Packages
- `npm` - Node Package Manager
- `jest` - JavaScript testing framework
- `eslint` - JavaScript linter
- `prettier` - Code formatter
- `snyk` - Security vulnerability scanner
- `@types/node` - TypeScript definitions for Node.js
- `typescript` - TypeScript compiler

## 🔧 Customization

### Adding New Packages

1. Edit the appropriate `packages.txt` file
2. Re-run the setup script with `--force` flag:

```bash
./setup-global-npm-volume.sh \
  --volume-prefix your-prefix \
  --packages-file examples/your-type/packages.txt \
  --force
```

### Customizing Docker Images

Modify the `image` field in the `docker-compose.yml` files:

```yaml
services:
  your-service:
    image: node:20-alpine  # Change this
    # ... rest of configuration
```

### Environment Variables

Add custom environment variables to the `docker-compose.yml` files:

```yaml
services:
  your-service:
    environment:
      - PATH=/home/node/.npm-global/bin:$PATH
      - NODE_ENV=development
      - CUSTOM_VAR=value  # Add this
```

## 🐳 Docker Compose Profiles

The CI/CD example uses Docker Compose profiles to run different pipeline stages:

```bash
# Run specific stages
docker-compose --profile build up builder
docker-compose --profile test up tester
docker-compose --profile lint up linter
docker-compose --profile security up security

# Run multiple stages
docker-compose --profile build --profile test up
```

## 📝 Best Practices

1. **Version Control**: Commit your `packages.txt` files to version control
2. **Documentation**: Document your setup in project README files
3. **Security**: Use specific user IDs instead of root
4. **Performance**: Enable cache for faster subsequent installs
5. **Maintenance**: Regularly update base images and packages

## 🔍 Troubleshooting

### Volume Already Exists

```bash
# Force reinitialization
./setup-global-npm-volume.sh \
  --volume-prefix your-prefix \
  --packages-file examples/your-type/packages.txt \
  --force
```

### Permission Issues

```bash
# Specify user and group IDs
./setup-global-npm-volume.sh \
  --volume-prefix your-prefix \
  --user nodeuser \
  --uid 1001 \
  --gid 1001 \
  --packages-file examples/your-type/packages.txt
```

### Package Installation Fails

```bash
# Enable verbose output
./setup-global-npm-volume.sh \
  --volume-prefix your-prefix \
  --packages-file examples/your-type/packages.txt \
  --verbose
```

## 🤝 Contributing

To add new examples or improve existing ones:

1. Create a new directory under `examples/`
2. Add `docker-compose.yml` and `packages.txt` files
3. Update this `USAGE.md` file
4. Test your examples thoroughly
5. Submit a pull request

For more detailed information, refer to the main [README.md](../README.md) and [documentation](../docs/npm-global-volume-manager.md).