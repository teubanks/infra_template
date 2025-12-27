# Jenkins Controller Dockerfile
# Based on official Jenkins image with required plugins

FROM jenkins/jenkins:2.528.3-jdk21

USER root

# Install additional tools
RUN apt-get update && \
    apt-get install -y \
    git \
    curl \
    wget \
    unzip \
    jq \
    docker.io \
    kubectl && \
    rm -rf /var/lib/apt/lists/*

# Install kubectl (latest version)
RUN curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl" && \
    chmod +x kubectl && \
    mv kubectl /usr/local/bin/

# Install AWS CLI (if needed for AWS deployments)
RUN curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip" && \
    unzip awscliv2.zip && \
    ./aws/install && \
    rm -rf aws awscliv2.zip

# Install gcloud CLI (if needed for GCP deployments)
RUN echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" | tee -a /etc/apt/sources.list.d/google-cloud-sdk.list && \
    curl https://packages.cloud.google.com/apt/doc/apt-key.gpg | apt-key --keyring /usr/share/keyrings/cloud.google.gpg add - && \
    apt-get update && \
    apt-get install -y google-cloud-sdk && \
    rm -rf /var/lib/apt/lists/*

# Switch back to jenkins user
USER jenkins

# Copy plugins list
COPY plugins.txt /usr/share/jenkins/ref/plugins.txt

# Install plugins
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt

# Copy JCasC configuration
COPY casc/ /var/jenkins_config/

# Set environment variable for JCasC
ENV CASC_JENKINS_CONFIG=/var/jenkins_config

