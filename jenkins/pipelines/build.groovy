#!/usr/bin/env groovy
/**
 * Build Pipeline
 * Builds container images and pushes to cloud-appropriate registry
 */

pipeline {
    agent {
        kubernetes {
            label 'jenkins-agent'
            yaml """
apiVersion: v1
kind: Pod
spec:
  containers:
  - name: docker
    image: docker:latest
    command: ['cat']
    tty: true
    volumeMounts:
    - name: docker-sock
      mountPath: /var/run/docker.sock
  volumes:
  - name: docker-sock
    hostPath:
      path: /var/run/docker.sock
"""
        }
    }

    parameters {
        string(name: 'IMAGE_NAME', defaultValue: '', description: 'Container image name')
        string(name: 'IMAGE_TAG', defaultValue: '', description: 'Image tag (branch, tag, or commit SHA)')
        choice(name: 'CLOUD_PROVIDER', choices: ['aws', 'gcp', 'auto'], description: 'Cloud provider (auto detects from repo)')
        string(name: 'DOCKERFILE_PATH', defaultValue: 'Dockerfile', description: 'Path to Dockerfile')
        string(name: 'BUILD_CONTEXT', defaultValue: '.', description: 'Build context path')
    }

    environment {
        // Auto-detect cloud provider if set to 'auto'
        CLOUD = "${params.CLOUD_PROVIDER == 'auto' ? sh(script: 'cd ${WORKSPACE} && ./scripts/detect-cloud.sh --provider', returnStdout: true).trim() : params.CLOUD_PROVIDER}"

        // Set registry based on cloud provider
        REGISTRY = "${env.CLOUD == 'aws' ? sh(script: 'aws ecr describe-registries --query "registries[0].registryUri" --output text 2>/dev/null || echo "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"', returnStdout: true).trim() : env.CLOUD == 'gcp' ? sh(script: 'gcloud config get-value project', returnStdout: true).trim() + '.gcr.io' : 'docker.io'}"

        // Image reference
        IMAGE_REF = "${env.REGISTRY}/${params.IMAGE_NAME}:${params.IMAGE_TAG}"
        IMAGE_LATEST = "${env.REGISTRY}/${params.IMAGE_NAME}:latest"
    }

    stages {
        stage('Checkout') {
            steps {
                script {
                    if (params.IMAGE_TAG == '') {
                        // Use current commit SHA if tag not provided
                        env.IMAGE_TAG = sh(script: 'git rev-parse --short HEAD', returnStdout: true).trim()
                        env.IMAGE_REF = "${env.REGISTRY}/${params.IMAGE_NAME}:${env.IMAGE_TAG}"
                    }
                }
                checkout scm
            }
        }

        stage('Detect Cloud Provider') {
            steps {
                script {
                    if (params.CLOUD_PROVIDER == 'auto') {
                        sh '''
                            cd ${WORKSPACE}
                            if [ -f scripts/detect-cloud.sh ]; then
                                CLOUD=$(./scripts/detect-cloud.sh --provider)
                                echo "Detected cloud provider: $CLOUD"
                            else
                                echo "Cloud detection script not found, defaulting to docker.io"
                                CLOUD="none"
                            fi
                        '''
                    }
                }
            }
        }

        stage('Authenticate to Registry') {
            steps {
                script {
                    if (env.CLOUD == 'aws') {
                        sh '''
                            aws ecr get-login-password --region ${AWS_REGION} | \
                            docker login --username AWS --password-stdin ${REGISTRY}
                        '''
                    } else if (env.CLOUD == 'gcp') {
                        sh '''
                            gcloud auth configure-docker --quiet
                        '''
                    }
                }
            }
        }

        stage('Build Image') {
            steps {
                script {
                    sh """
                        docker build \
                            -f ${params.DOCKERFILE_PATH} \
                            -t ${env.IMAGE_REF} \
                            -t ${env.IMAGE_LATEST} \
                            ${params.BUILD_CONTEXT}
                    """
                }
            }
        }

        stage('Push Image') {
            steps {
                script {
                    sh """
                        docker push ${env.IMAGE_REF}
                        docker push ${env.IMAGE_LATEST}
                    """
                }
            }
        }

        stage('Output') {
            steps {
                script {
                    echo "Image built and pushed successfully!"
                    echo "Image: ${env.IMAGE_REF}"
                    echo "Latest: ${env.IMAGE_LATEST}"

                    // Store image reference for downstream jobs
                    writeFile file: 'image-ref.txt', text: env.IMAGE_REF
                    archiveArtifacts artifacts: 'image-ref.txt', fingerprint: true
                }
            }
        }
    }

    post {
        success {
            echo "Build completed successfully. Image: ${env.IMAGE_REF}"
        }
        failure {
            echo "Build failed. Check logs for details."
        }
        always {
            // Cleanup
            sh 'docker system prune -f || true'
        }
    }
}

