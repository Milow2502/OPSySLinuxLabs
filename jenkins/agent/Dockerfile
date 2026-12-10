FROM jenkins/inbound-agent:latest

USER root

# Інструменти для збірки RPM та DEB безпосередньо на агенті
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential \
        ca-certificates \
        cpio \
        curl \
        debhelper \
        devscripts \
        dpkg-dev \
        fakeroot \
        git \
        rpm \
        rpm2cpio \
        shellcheck \
    && rm -rf /var/lib/apt/lists/*

# Docker CLI — щоб Pipeline міг запускати контейнери для install-тестів
# (сокет /var/run/docker.sock монтується з хоста у docker-compose.yml)
RUN install -m 0755 -d /etc/apt/keyrings \
    && curl -fsSL https://download.docker.com/linux/debian/gpg \
         -o /etc/apt/keyrings/docker.asc \
    && chmod a+r /etc/apt/keyrings/docker.asc \
    && echo "deb [arch=$(dpkg --print-architecture) \
signed-by=/etc/apt/keyrings/docker.asc] \
https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
         > /etc/apt/sources.list.d/docker.list \
    && apt-get update && apt-get install -y --no-install-recommends \
        docker-ce-cli \
    && rm -rf /var/lib/apt/lists/*

USER jenkins

# GitHub host keys — щоб git-клієнт на агенті міг перевірити host key
RUN mkdir -p /home/jenkins/.ssh \
    && ssh-keyscan -t ed25519,rsa github.com >> /home/jenkins/.ssh/known_hosts 2>/dev/null \
    && chmod 600 /home/jenkins/.ssh/known_hosts
