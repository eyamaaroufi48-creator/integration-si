
FROM jenkins/jenkins:lts-jdk21

USER root

# Install Docker tooling
RUN apt-get update \
    && apt-get install -y docker.io \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

USER jenkins

# Install Jenkins plugins
COPY plugins.txt /usr/share/jenkins/ref/plugins.txt

RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt

# Copy Jenkins Configuration as Code
COPY casc.yaml /usr/share/jenkins/ref/casc.yaml

# Tell Jenkins where to find its configuration
ENV CASC_JENKINS_CONFIG=/usr/share/jenkins/ref/casc.yaml
# Disable the initial setup wizard
ENV JAVA_OPTS="-Djenkins.install.runSetupWizard=false"