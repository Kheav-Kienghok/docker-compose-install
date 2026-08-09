#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# Docker Engine + Docker Compose Installer
#
# Supported:
#   Ubuntu
#   Debian
#   CentOS Stream / CentOS
#   RHEL
#   Rocky Linux
#   AlmaLinux
#   Fedora
#
# Usage:
#   chmod +x install-docker.sh
#   sudo ./install-docker.sh
#
# ============================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
    exit 1
}

# ------------------------------------------------------------
# Check root
# ------------------------------------------------------------

if [[ "${EUID}" -ne 0 ]]; then
    error "Please run this script with sudo or as root."
fi

# ------------------------------------------------------------
# Detect OS
# ------------------------------------------------------------

if [[ ! -f /etc/os-release ]]; then
    error "Cannot detect operating system."
fi

source /etc/os-release

OS_ID="${ID,,}"
OS_LIKE="${ID_LIKE:-}"
OS_VERSION="${VERSION_ID:-unknown}"

log "Detected OS: ${PRETTY_NAME:-$OS_ID}"
log "Version: ${OS_VERSION}"

# ------------------------------------------------------------
# Remove conflicting/old Docker packages
# ------------------------------------------------------------

remove_old_docker_debian() {
    log "Removing old Docker packages if present..."

    apt-get remove -y \
        docker.io \
        docker-doc \
        docker-compose \
        docker-compose-v2 \
        podman-docker \
        containerd \
        runc \
        2>/dev/null || true
}

remove_old_docker_rhel() {
    log "Removing old Docker packages if present..."

    dnf remove -y \
        docker \
        docker-client \
        docker-client-latest \
        docker-common \
        docker-latest \
        docker-latest-logrotate \
        docker-logrotate \
        docker-engine \
        podman-docker \
        runc \
        2>/dev/null || true
}

# ------------------------------------------------------------
# Debian / Ubuntu
# ------------------------------------------------------------

install_debian_docker() {
    log "Installing Docker on Debian/Ubuntu..."

    export DEBIAN_FRONTEND=noninteractive

    apt-get update

    apt-get install -y \
        ca-certificates \
        curl

    remove_old_docker_debian

    # Docker GPG key
    install -m 0755 -d /etc/apt/keyrings

    curl -fsSL \
        https://download.docker.com/linux/${OS_ID}/gpg \
        -o /etc/apt/keyrings/docker.asc

    chmod a+r /etc/apt/keyrings/docker.asc

    # Docker repository
    cat > /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/${OS_ID}
Suites: ${VERSION_CODENAME}
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

    log "Docker repository added."

    apt-get update

    apt-get install -y \
        docker-ce \
        docker-ce-cli \
        containerd.io \
        docker-buildx-plugin \
        docker-compose-plugin

    log "Docker packages installed."
}

# ------------------------------------------------------------
# RHEL / CentOS / Rocky / AlmaLinux / Fedora
# ------------------------------------------------------------

install_rhel_docker() {
    log "Installing Docker on RHEL-based system..."

    # Fedora uses dnf directly.
    if [[ "$OS_ID" == "fedora" ]]; then
        dnf -y install dnf-plugins-core
    else
        dnf -y install dnf-plugins-core
    fi

    remove_old_docker_rhel

    # Remove old Docker repository if present
    rm -f /etc/yum.repos.d/docker-ce.repo

    # Docker official repository
    dnf config-manager \
        --add-repo \
        https://download.docker.com/linux/${OS_ID}/docker-ce.repo

    log "Docker repository added."

    dnf install -y \
        docker-ce \
        docker-ce-cli \
        containerd.io \
        docker-buildx-plugin \
        docker-compose-plugin

    log "Docker packages installed."
}

# ------------------------------------------------------------
# Install Docker based on OS
# ------------------------------------------------------------

case "$OS_ID" in

    ubuntu)
        install_debian_docker
        ;;

    debian)
        install_debian_docker
        ;;

    fedora)
        install_rhel_docker
        ;;

    centos)
        install_rhel_docker
        ;;

    rhel)
        install_rhel_docker
        ;;

    rocky)
        install_rhel_docker
        ;;

    almalinux)
        install_rhel_docker
        ;;

    *)
        # Check ID_LIKE for derivatives
        if [[ "$OS_LIKE" == *"debian"* ]]; then
            warn "Unknown Debian-based distribution: ${OS_ID}"
            install_debian_docker

        elif [[ "$OS_LIKE" == *"rhel"* ]] || \
             [[ "$OS_LIKE" == *"fedora"* ]] || \
             [[ "$OS_LIKE" == *"centos"* ]]; then

            warn "Unknown RHEL-based distribution: ${OS_ID}"
            install_rhel_docker

        else
            error "Unsupported operating system: ${OS_ID}"
        fi
        ;;

esac

# ------------------------------------------------------------
# Enable and start Docker
# ------------------------------------------------------------

log "Enabling Docker service..."

systemctl enable --now docker

# ------------------------------------------------------------
# Add the invoking user to docker group
# ------------------------------------------------------------

TARGET_USER="${SUDO_USER:-}"

if [[ -n "$TARGET_USER" ]] && id "$TARGET_USER" &>/dev/null; then
    log "Adding ${TARGET_USER} to the docker group..."

    groupadd -f docker
    usermod -aG docker "$TARGET_USER"

    log "User ${TARGET_USER} added to docker group."
    warn "Log out and log back in for the group change to take effect."
else
    warn "Could not determine the non-root user."
    warn "You can manually run: usermod -aG docker <username>"
fi

# ------------------------------------------------------------
# Verify installation
# ------------------------------------------------------------

echo
log "Checking Docker installation..."

docker --version

echo
log "Checking Docker Compose..."

docker compose version

echo
log "Testing Docker Engine..."

if docker run --rm hello-world >/dev/null 2>&1; then
    echo
    echo -e "${GREEN}============================================${NC}"
    echo -e "${GREEN} Docker installation successful!${NC}"
    echo -e "${GREEN}============================================${NC}"
    echo
    echo "Docker:"
    docker --version
    echo
    echo "Docker Compose:"
    docker compose version
    echo
    echo "If you were added to the docker group,"
    echo "log out and log back in before using Docker"
    echo "without sudo."
else
    warn "Docker installed, but the hello-world test failed."
    warn "Check: systemctl status docker"
fi
