#!/usr/bin/env groovy
/**
 * Deploy Pipeline
 * Deploys application to Kubernetes cluster based on environment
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
  - name: kubectl
    image: bitnami/kubectl:latest
    command: ['cat']
    tty: true
    volumeMounts:
    - name: kubeconfig
      mountPath: /root/.kube
      readOnly: true
  volumes:
  - name: kubeconfig
    secret:
      secretName: jenkins-kubeconfig
"""
        }
    }

    parameters {
        choice(name: 'ENVIRONMENT', choices: ['development', 'develop-01', 'production'], description: 'Target environment')
        string(name: 'NAMESPACE', defaultValue: '', description: 'Kubernetes namespace (defaults to environment name)')
        string(name: 'DEPLOYMENT_NAME', defaultValue: '', description: 'Deployment name')
        string(name: 'CONTAINER_NAME', defaultValue: '', description: 'Container name in deployment')
        string(name: 'IMAGE_REF', defaultValue: '', description: 'Full image reference (registry/image:tag)')
        choice(name: 'CLUSTER_CONTEXT', choices: ['auto', 'production', 'nonprod'], description: 'Kubernetes cluster context (auto selects based on environment)')
    }

    environment {
        NAMESPACE = "${params.NAMESPACE != '' ? params.NAMESPACE : params.ENVIRONMENT}"

        // Select cluster context based on environment
        KUBECTL_CONTEXT = "${params.CLUSTER_CONTEXT == 'auto' ? (params.ENVIRONMENT == 'production' ? 'production' : 'nonprod') : params.CLUSTER_CONTEXT}"
    }

    stages {
        stage('Validate Parameters') {
            steps {
                script {
                    if (params.DEPLOYMENT_NAME == '') {
                        error("DEPLOYMENT_NAME parameter is required")
                    }
                    if (params.CONTAINER_NAME == '') {
                        error("CONTAINER_NAME parameter is required")
                    }
                    if (params.IMAGE_REF == '') {
                        error("IMAGE_REF parameter is required")
                    }

                    echo "Deployment Configuration:"
                    echo "  Environment: ${params.ENVIRONMENT}"
                    echo "  Namespace: ${env.NAMESPACE}"
                    echo "  Deployment: ${params.DEPLOYMENT_NAME}"
                    echo "  Container: ${params.CONTAINER_NAME}"
                    echo "  Image: ${params.IMAGE_REF}"
                    echo "  Cluster Context: ${env.KUBECTL_CONTEXT}"
                }
            }
        }

        stage('Set Kubernetes Context') {
            steps {
                script {
                    sh """
                        kubectl config use-context ${env.KUBECTL_CONTEXT}
                        kubectl config current-context
                    """
                }
            }
        }

        stage('Verify Namespace') {
            steps {
                script {
                    sh """
                        kubectl get namespace ${env.NAMESPACE} || \
                        kubectl create namespace ${env.NAMESPACE}
                    """
                }
            }
        }

        stage('Update Deployment') {
            steps {
                script {
                    sh """
                        kubectl set image deployment/${params.DEPLOYMENT_NAME} \
                            ${params.CONTAINER_NAME}=${params.IMAGE_REF} \
                            -n ${env.NAMESPACE} \
                            --record
                    """
                }
            }
        }

        stage('Wait for Rollout') {
            steps {
                script {
                    sh """
                        kubectl rollout status deployment/${params.DEPLOYMENT_NAME} \
                            -n ${env.NAMESPACE} \
                            --timeout=300s
                    """
                }
            }
        }

        stage('Verify Deployment') {
            steps {
                script {
                    sh """
                        kubectl get deployment ${params.DEPLOYMENT_NAME} -n ${env.NAMESPACE}
                        kubectl get pods -l app=${params.DEPLOYMENT_NAME} -n ${env.NAMESPACE}
                    """
                }
            }
        }

        stage('Health Check') {
            steps {
                script {
                    // Wait a bit for pods to be ready
                    sleep(time: 10, unit: 'SECONDS')

                    sh """
                        kubectl get pods -l app=${params.DEPLOYMENT_NAME} -n ${env.NAMESPACE} \
                            -o jsonpath='{.items[*].status.phase}' | grep -q Running || \
                            (echo "Warning: Not all pods are in Running state" && exit 1)
                    """
                }
            }
        }
    }

    post {
        success {
            echo "Deployment completed successfully!"
            echo "Environment: ${params.ENVIRONMENT}"
            echo "Namespace: ${env.NAMESPACE}"
            echo "Deployment: ${params.DEPLOYMENT_NAME}"
            echo "Image: ${params.IMAGE_REF}"
        }
        failure {
            echo "Deployment failed. Check logs for details."
            script {
                sh """
                    kubectl describe deployment ${params.DEPLOYMENT_NAME} -n ${env.NAMESPACE} || true
                    kubectl logs -l app=${params.DEPLOYMENT_NAME} -n ${env.NAMESPACE} --tail=50 || true
                """
            }
        }
        always {
            // Output deployment status
            script {
                sh """
                    echo "=== Deployment Status ==="
                    kubectl get deployment ${params.DEPLOYMENT_NAME} -n ${env.NAMESPACE} || true
                    echo ""
                    echo "=== Pod Status ==="
                    kubectl get pods -l app=${params.DEPLOYMENT_NAME} -n ${env.NAMESPACE} || true
                """
            }
        }
    }
}

