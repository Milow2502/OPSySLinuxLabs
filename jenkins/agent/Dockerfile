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

USER jenkins

# GitHub host keys — щоб git-клієнт на агенті міг перевірити host key
RUN mkdir -p /home/jenkins/.ssh \
    && ssh-keyscan -t ed25519,rsa github.com >> /home/jenkins/.ssh/known_hosts 2>/dev/null \
    && chmod 600 /home/jenkins/.ssh/known_hosts
