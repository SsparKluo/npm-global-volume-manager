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

---

# 📚 Usage Guide

本项目包含两个脚本，用于管理 Docker 容器中的全局 npm 包：

1. `setup-global-npm-volume.sh` - 创建外部 Docker 卷并安装全局 npm 包
2. `setup-container-npm-env.sh` - 在容器内配置 npm 环境以使用外部卷

## 工作流程

### 步骤 1: 创建外部卷并安装包

```bash
# 基本用法 - 使用默认设置
./setup-global-npm-volume.sh

# 自定义镜像和包
./setup-global-npm-volume.sh --image node:20-alpine --packages 'typescript prettier eslint'

# 从文件读取包列表
./setup-global-npm-volume.sh --packages-file packages.txt

# 使用自定义卷前缀
./setup-global-npm-volume.sh --volume-prefix myproject

# 同步主机配置
./setup-global-npm-volume.sh --sync-config

# 清理选项示例
./setup-global-npm-volume.sh --remove-image --keep-container
```

### 步骤 2: 在容器中使用这些卷

#### 方法 1: 使用 docker-compose.yml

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

#### 方法 2: 使用 docker run

```bash
# 基本用法
docker run --rm \
  -v npm_global_npm:/home/node/.npm-global \
  -v npm_global_config:/home/node/.config \
  -v npm_global_local:/home/node/.local \
  -e PATH=/home/node/.npm-global/bin:$PATH \
  node:18-alpine \
  sh -c "setup-container-npm-env.sh && your-command"

# 自定义用户和目录
docker run --rm \
  -v myproject_npm:/home/appuser/.npm-global \
  -v myproject_config:/home/appuser/.config \
  -v myproject_local:/home/appuser/.local \
  -e PATH=/home/appuser/.npm-global/bin:$PATH \
  node:18-alpine \
  sh -c "setup-container-npm-env.sh --user appuser --uid 1001 --gid 1001 && your-command"
```

#### 方法 3: 在 Dockerfile 中使用

```dockerfile
FROM node:18-alpine

# 复制环境设置脚本到容器中
COPY setup-container-npm-env.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/setup-container-npm-env.sh

# 设置环境变量
ENV NPM_GLOBAL_DIR=/home/node/.npm-global
ENV PATH=$NPM_GLOBAL_DIR/bin:$PATH

# 在容器启动时运行设置脚本
CMD ["sh", "-c", "setup-container-npm-env.sh && your-command"]
```

---

## 高级用法

### 1. 验证容器环境设置

```bash
# 在容器内验证设置
docker run --rm \
  -v npm_global_npm:/home/node/.npm-global \
  -v npm_global_config:/home/node/.config \
  -v npm_global_local:/home/node/.local \
  -e PATH=/home/node/.npm-global/bin:$PATH \
  node:18-alpine \
  setup-container-npm-env.sh --verify-only
```

### 2. 强制重新配置

```bash
# 在容器内强制重新配置
docker run --rm \
  -v npm_global_npm:/home/node/.npm-global \
  -v npm_global_config:/home/node/.config \
  -v npm_global_local:/home/node/.local \
  -e PATH=/home/node/.npm-global/bin:$PATH \
  node:18-alpine \
  setup-container-npm-env.sh --force --verbose
```

### 3. 使用不同的 shell 配置

```bash
# 使用 zsh 配置
docker run --rm \
  -v npm_global_npm:/home/node/.npm-global \
  -v npm_global_config:/home/node/.config \
  -v npm_global_local:/home/node/.local \
  -e PATH=/home/node/.npm-global/bin:$PATH \
  node:18-alpine \
  setup-container-npm-env.sh --shell-config zshrc
```

### 4. 自定义目录结构

```bash
# 使用自定义目录
docker run --rm \
  -v my_npm_volume:/custom/npm/path \
  -v my_config_volume:/custom/config/path \
  -v my_local_volume:/custom/local/path \
  -e PATH=/custom/npm/path/bin:$PATH \
  node:18-alpine \
  setup-container-npm-env.sh \
    --npm-dir /custom/npm/path \
    --config-dir /custom/config/path \
    --local-dir /custom/local/path
```

---

## 环境变量

### setup-global-npm-volume.sh

```bash
# 设置默认值
export NPM_GLOBAL_IMAGE=node:18-alpine
export NPM_GLOBAL_VOLUME_PREFIX=npm_global
export NPM_GLOBAL_PACKAGES="typescript prettier"
export NPM_GLOBAL_REGISTRY=https://registry.npmjs.org/
export NPM_GLOBAL_USER=node
export NPM_GLOBAL_UID=1000
export NPM_GLOBAL_GID=1000
export NPM_GLOBAL_REMOVE_CONTAINER=true
export NPM_GLOBAL_REMOVE_IMAGE=false
```

### setup-container-npm-env.sh

```bash
# 设置容器内默认值
export NPM_CONTAINER_USER=node
export NPM_CONTAINER_UID=1000
export NPM_CONTAINER_GID=1000
export NPM_GLOBAL_DIR=/home/node/.npm-global
export NPM_CONFIG_DIR=/home/node/.config
export NPM_LOCAL_DIR=/home/node/.local
export SHELL_CONFIG=bashrc
```

---

## 故障排除

### 1. 权限问题

```bash
# 检查卷权限
docker run --rm \
  -v npm_global_npm:/data \
  alpine \
  ls -la /data

# 修复权限
docker run --rm \
  -v npm_global_npm:/data \
  alpine \
  sh -c "chown -R 1000:1000 /data"
```

### 2. 包未找到

```bash
# 验证 npm 配置
docker run --rm \
  -v npm_global_npm:/home/node/.npm-global \
  -e PATH=/home/node/.npm-global/bin:$PATH \
  node:18-alpine \
  sh -c "npm config get prefix && npm list -g --depth=0"
```

### 3. PATH 问题

```bash
# 检查 PATH
docker run --rm \
  -v npm_global_npm:/home/node/.npm-global \
  -e PATH=/home/node/.npm-global/bin:$PATH \
  node:18-alpine \
  sh -c "echo \$PATH && which npm"
```

---

## 最佳实践

1. **使用一致的卷名称**：在所有容器中使用相同的卷名称前缀
2. **定期清理**：使用脚本的清理选项来管理临时容器和镜像
3. **验证设置**：使用 `--verify-only` 选项来验证容器环境设置
4. **备份配置**：定期备份重要的配置卷
5. **使用环境变量**：通过环境变量来管理默认设置

---

## 📁 Project Structure

```
npm-global-volume-manager/
├── README.md                           # This file
├── setup-global-npm-volume.sh          # Main setup script
├── setup-container-npm-env.sh          # Container env setup script
├── docs/
│   └── npm-global-volume-manager.md    # Detailed documentation
├── examples/
│   ├── docker-compose-examples.yml     # Docker Compose examples
│   ├── package-examples.json           # Package list examples
│   ├── package-examples.txt            # Package list examples
│   ├── frontend/                       # Frontend project examples
│   ├── backend/                        # Backend project examples
│   ├── monorepo/                       # Monorepo project examples
│   └── ci-cd/                          # CI/CD pipeline examples
└── scripts/                            # Helper scripts
```

---

## 🛠️ 贡献与扩展建议

- **支持更多包格式**（如 CSV、XML）
- **支持 Yarn、pnpm 等包管理器**
- **卷的备份/恢复功能**
- **包版本锁定**
- **健康检查与监控**

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 🙏 Acknowledgments

- Built with ❤️ for the Docker and Node.js community
- Inspired by the need for consistent development environments across projects
- Designed to simplify global npm package management in containerized workflows

---

**Note**: This script is provided as-is for educational and development purposes. Always test in your environment before using in production.
