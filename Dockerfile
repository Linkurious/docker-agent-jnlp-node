ARG PRIVATE_REGISTRY=hub.docker.nexus3.linkurious.net/
FROM ${PRIVATE_REGISTRY}linkurious/docker-agent-jnlp:0.0.50

LABEL maintainer="Edward Nys <edward@linkurio.us>"
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

USER root

# Latest Google Chrome installation package
RUN curl -fsSL https://dl.google.com/linux/linux_signing_key.pub | gpg --dearmor -o /usr/share/keyrings/chrome-keyring.gpg \
  && sh -c 'echo "deb [arch=amd64 signed-by=/usr/share/keyrings/chrome-keyring.gpg] https://dl-ssl.google.com/linux/chrome/deb/ stable main" >> /etc/apt/sources.list.d/google-chrome.list'

# Latest Ubuntu Google Chrome, XVFB and JRE installs
# renovate: datasource=deb depName=google-chrome-stable versioning=loose
ARG GOOGLE_CHROME_STABLE_VERSION=158.0.8127.107-1
# renovate: datasource=custom.debian-trixie depName=firefox-esr versioning=loose
ARG FIREFOX_ESR_VERSION=153.8.0esr-1~deb13u1
RUN apt-get update -qqy && \
    apt-get -qqy install  --no-install-recommends \
        #xvfb=2:1.20.4-1 \
        #xauth=1:1.0.10-1 \
        google-chrome-stable=$GOOGLE_CHROME_STABLE_VERSION \
        firefox-esr=$FIREFOX_ESR_VERSION \
        && apt-get clean \
        && rm -rf /var/lib/apt/lists/*
#RUN echo kernel.unprivileged_userns_clone = 1 | tee /etc/sysctl.d/00-local-userns.conf

USER jenkins

# renovate: datasource=github-releases depName=nvm-sh/nvm
ARG NVM_VERSION=v0.41.0
# renovate: datasource=node-version depName=node versioning=node
ARG NODE_22_VERSION=22.23.5
# renovate: datasource=node-version depName=node versioning=node
ARG NODE_24_VERSION=24.22.3
# renovate: datasource=node-version depName=node versioning=node
ARG NODE_26_VERSION=26.13.1
# hadolint ignore=SC1091, SC2016
RUN git clone --depth 1 --branch "$NVM_VERSION" https://github.com/nvm-sh/nvm.git ~/.nvm && \
    echo -e 'export NVM_DIR="$HOME/.nvm"\n[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm\n' >> ~/.bashrc \
    && echo -e 'export NVM_DIR="$HOME/.nvm"\n[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm\n' >> ~/.profile \
    && source ~/.bashrc \
    && export NVM_DIR="$HOME/.nvm" && \. "$NVM_DIR/nvm.sh" \
    && nvm install "$NODE_22_VERSION" \
    && nvm install "$NODE_24_VERSION" \
    && nvm install "$NODE_26_VERSION"

# OPS-2905: supply-chain mitigation. npm >= 11.19.0 (node 24.21.0+) supports min-release-age.
# Written to the *global* npmrc of the node 24 install only ($PREFIX/etc/npmrc), because npm bundled
# with node 20/22 does not know these keys and would warn about unknown config on every command.
# A project or user .npmrc still takes precedence.
# hadolint ignore=SC1091
RUN export NVM_DIR="$HOME/.nvm" && \. "$NVM_DIR/nvm.sh" \
    && nvm use "$NODE_24_VERSION" >/dev/null \
    && mkdir -p "$(npm config get prefix)/etc" \
    && printf 'min-release-age=7\nmin-release-age-exclude=@linkurious/*\n' > "$(npm config get prefix)/etc/npmrc" \
    && npm config get min-release-age

# for loading profile, to make nvm available for sh
ENV ENV='$HOME/.profile'
# hadolint ignore=SC1091
RUN export NVM_DIR="$HOME/.nvm" && \. "$NVM_DIR/nvm.sh"
ENV PUPPETEER_SKIP_CHROMIUM_DOWNLOAD=true \
    PUPPETEER_EXECUTABLE_PATH=/usr/bin/google-chrome-stable
COPY .angular-config.json /home/jenkins/.angular-config.json

ARG BUILD_VERSION
LABEL maintainer="Edward Nys <edward@linkurio.us>" \
      org.opencontainers.image.description="Linkurious jenkins jnlp agent node" \
      org.opencontainers.image.documentation="https://github.com/Linkurious/docker-agent-jnlp-node" \
      org.opencontainers.image.title="Jenkins jnlp agent node for Linkurious" \
      org.opencontainers.image.url="https://github.com/Linkurious/docker-agent-jnlp-node" \
      org.opencontainers.image.source="https://github.com/Linkurious/docker-agent-jnlp-node" \
      org.opencontainers.image.vendor="Linkurious" \
      org.opencontainers.image.version="${BUILD_VERSION}"
