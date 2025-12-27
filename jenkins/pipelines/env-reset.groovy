#!/usr/bin/env groovy
/**
 * Environment Reset Pipeline
 * Resets a feature environment by destroying and recreating infrastructure
 * with safety controls to prevent accidental production resets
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
  - name: terraform
    image: hashicorp/terraform:latest
    command: ['cat']
    tty: true
    env:
    - name: AWS_REGION
      value: '${AWS_REGION ?: "us-west-2"}'
    - name: GOOGLE_APPLICATION_CREDENTIALS
      value: '/var/secrets/google/key.json'
    volumeMounts:
    - name: aws-credentials
      mountPath: /root/.aws
      readOnly: true
    - name: gcp-credentials
      mountPath: /var/secrets/google
      readOnly: true
  volumes:
  - name: aws-credentials
    secret:
      secretName: aws-credentials
      optional: true
  - name: gcp-credentials
    secret:
      secretName: gcp-credentials
      optional: true
"""
        }
    }

    parameters {
        choice(name: 'TARGET_ENV', choices: ['development', 'develop-01'], description: 'Target environment to reset')
        choice(name: 'CLOUD_PROVIDER', choices: ['aws', 'gcp', 'auto'], description: 'Cloud provider (auto detects from repo)')
        booleanParam(name: 'RESTORE_DB', defaultValue: true, description: 'Restore database from development after reset')
        booleanParam(name: 'FORCE', defaultValue: false, description: 'Skip confirmation prompts')
    }

    environment {
        CLOUD = "${params.CLOUD_PROVIDER == 'auto' ? sh(script: 'cd ${WORKSPACE} && ./scripts/detect-cloud.sh --provider', returnStdout: true).trim() : params.CLOUD_PROVIDER}"
    }

    stages {
        stage('Validate Parameters') {
            steps {
                script {
                    // Safety check: never reset production
                    if (params.TARGET_ENV == 'production') {
                        error("Production environment cannot be reset. This is a safety measure.")
                    }

                    echo "Environment Reset Configuration:"
                    echo "  Target Environment: ${params.TARGET_ENV}"
                    echo "  Cloud Provider: ${env.CLOUD}"
                    echo "  Restore Database: ${params.RESTORE_DB}"
                    echo "  Force: ${params.FORCE}"
                }
            }
        }

        stage('Confirm Reset') {
            when {
                expression { !params.FORCE }
            }
            steps {
                script {
                    def proceed = input(
                        id: 'confirmReset',
                        message: "WARNING: This will destroy and recreate the ${params.TARGET_ENV} environment. Continue?",
                        parameters: [
                            choice(
                                name: 'confirm',
                                choices: ['No', 'Yes'],
                                description: 'Confirm environment reset'
                            )
                        ]
                    )

                    if (proceed != 'Yes') {
                        error("Operation cancelled by user")
                    }
                }
            }
        }

        stage('Checkout') {
            steps {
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
                                error("Cloud detection script not found")
                            fi
                        '''
                    }
                }
            }
        }

        stage('Export Current State') {
            steps {
                script {
                    echo "Exporting current state as backup..."
                    // TODO: Implement state export/backup
                    sh '''
                        mkdir -p /tmp/env-reset-backup
                        echo "State backup placeholder"
                    '''
                }
            }
        }

        stage('Destroy Infrastructure') {
            steps {
                script {
                    echo "Destroying infrastructure for ${params.TARGET_ENV}..."
                    dir("terragrunt/${env.CLOUD}/${params.TARGET_ENV}") {
                        sh '''
                            # Find all terragrunt.hcl files and destroy
                            find . -name "terragrunt.hcl" -type f | while read config_file; do
                                config_dir=$(dirname "$config_file")
                                echo "Destroying: $config_dir"
                                cd "$config_dir"
                                terragrunt destroy -auto-approve || echo "Destroy failed for $config_dir (may not exist)"
                                cd - > /dev/null
                            done
                        '''
                    }
                }
            }
        }

        stage('Recreate Infrastructure') {
            steps {
                script {
                    echo "Recreating infrastructure for ${params.TARGET_ENV}..."
                    dir("terragrunt/${env.CLOUD}/${params.TARGET_ENV}") {
                        sh '''
                            # Find all terragrunt.hcl files and apply
                            find . -name "terragrunt.hcl" -type f | while read config_file; do
                                config_dir=$(dirname "$config_file")
                                echo "Creating: $config_dir"
                                cd "$config_dir"
                                terragrunt apply -auto-approve
                                cd - > /dev/null
                            done
                        '''
                    }
                }
            }
        }

        stage('Restore Database') {
            when {
                expression { params.RESTORE_DB }
            }
            steps {
                script {
                    echo "Restoring database from development..."
                    build job: 'db-copy',
                        parameters: [
                            choice(name: 'SOURCE_ENV', value: 'development'),
                            choice(name: 'DEST_ENV', value: params.TARGET_ENV),
                            choice(name: 'DB_TYPE', value: 'postgresql'),
                            string(name: 'DEST_DB_NAME', value: 'appdb'),
                            booleanParam(name: 'FORCE', value: true)
                        ],
                        wait: true
                }
            }
        }

        stage('Verify Environment Health') {
            steps {
                script {
                    echo "Verifying environment health..."
                    // TODO: Implement health checks
                    // - Check Kubernetes cluster connectivity
                    // - Verify database connectivity
                    // - Check application endpoints
                    sh '''
                        echo "Health check placeholder"
                        # kubectl get nodes --context=${TARGET_ENV == "production" ? "production" : "nonprod"}
                        # kubectl get pods -n ${TARGET_ENV}
                    '''
                }
            }
        }
    }

    post {
        success {
            echo "Environment reset completed successfully!"
            echo "Target Environment: ${params.TARGET_ENV}"
            echo "Cloud Provider: ${env.CLOUD}"
        }
        failure {
            echo "Environment reset failed. Check logs for details."
            echo "Note: Infrastructure may be in an inconsistent state. Manual intervention may be required."
        }
        always {
            // Cleanup
            sh 'rm -rf /tmp/env-reset-backup || true'
        }
    }
}

