# Docker Universal Installer

A simple Bash script that installs **Docker Engine and Docker Compose** on popular Linux distributions, including Ubuntu, Debian, CentOS, RHEL, Rocky Linux, AlmaLinux, and Fedora.

The script automatically detects the operating system, configures Docker's official repository, installs Docker and Compose, starts the Docker service, and optionally enables Docker usage without `sudo`.

## Quick Install

Download and run the script directly:

```bash
wget -O install-docker.sh https://raw.githubusercontent.com/Kheav-Kienghok/docker-compose-install/main/install-docker.sh
chmod +x install-docker.sh
sudo ./install-docker.sh
```

Or download and execute it in one command:

```bash
wget -qO- https://raw.githubusercontent.com/Kheav-Kienghok/docker-compose-install/main/install-docker.sh | sudo bash
```

After installation, verify:

```bash
docker --version
docker compose version
```

## Supported Systems

* Ubuntu
* Debian
* Fedora
* CentOS
* RHEL
* Rocky Linux
* AlmaLinux

