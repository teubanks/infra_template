# Troubleshooting Guide

## Common Issues and Solutions

### Terraform/Terragrunt Issues

#### Backend Initialization Failed

**Error:** `Error: Failed to get existing workspaces`

**Solution:**
1. Ensure backend resources exist:
   ```bash
   ./scripts/terraform-backend-init.sh \
     --cloud-provider aws \
     --environment development \
     --region us-west-2 \
     --project-name myproject
   ```

2. Verify credentials:
   - AWS: `aws sts get-caller-identity`
   - GCP: `gcloud auth list`

#### State Lock Error

**Error:** `Error acquiring the state lock`

**Solution:**
1. Check for stale locks:
   - AWS: Check DynamoDB table
   - GCP: Check GCS bucket

2. Force unlock (use with caution):
   ```bash
   terragrunt force-unlock <lock-id>
   ```

#### Module Not Found

**Error:** `Module not found`

**Solution:**
1. Verify module path is correct
2. Run `terragrunt init` to download modules
3. Check `source` path in `terragrunt.hcl`

### Kubernetes Issues

#### Cannot Connect to Cluster

**Error:** `Unable to connect to the server`

**Solution:**
1. Verify kubeconfig:
   ```bash
   kubectl config current-context
   kubectl config get-contexts
   ```

2. Update kubeconfig:
   ```bash
   # AWS
   aws eks update-kubeconfig --name <cluster-name> --region <region>

   # GCP
   gcloud container clusters get-credentials <cluster-name> --region <region>
   ```

3. Verify cluster exists:
   ```bash
   kubectl cluster-info
   ```

#### Pods Not Starting

**Error:** `ImagePullBackOff` or `CrashLoopBackOff`

**Solution:**
1. Check pod logs:
   ```bash
   kubectl logs <pod-name> -n <namespace>
   ```

2. Verify image exists:
   ```bash
   # AWS
   aws ecr describe-images --repository-name <repo> --image-ids imageTag=<tag>

   # GCP
   gcloud container images list-tags <image>
   ```

3. Check image pull secrets:
   ```bash
   kubectl get secrets -n <namespace>
   ```

#### Network Policy Blocking Traffic

**Error:** Pods cannot communicate

**Solution:**
1. Check network policies:
   ```bash
   kubectl get networkpolicies -n <namespace>
   kubectl describe networkpolicy <policy-name> -n <namespace>
   ```

2. Verify namespace labels match policy selectors
3. Temporarily disable network policy for testing:
   ```bash
   kubectl delete networkpolicy <policy-name> -n <namespace>
   ```

### Jenkins Issues

#### Jenkins Not Accessible

**Error:** Cannot access Jenkins UI

**Solution:**
1. Check Jenkins pod status:
   ```bash
   kubectl get pods -n jenkins
   kubectl logs -n jenkins deployment/jenkins
   ```

2. Check service:
   ```bash
   kubectl get svc -n jenkins
   kubectl port-forward -n jenkins svc/jenkins 8080:8080
   ```

3. Verify ingress (if configured):
   ```bash
   kubectl get ingress -n jenkins
   ```

#### Pipeline Fails with Authentication Error

**Error:** `Authentication failed` or `Access denied`

**Solution:**
1. Verify credentials in Jenkins:
   - Check AWS credentials secret
   - Check GCP service account secret

2. Verify service account permissions:
   ```bash
   kubectl describe sa jenkins -n jenkins
   kubectl get clusterrolebinding jenkins
   ```

3. Check cloud provider authentication:
   ```bash
   # In Jenkins pod
   aws sts get-caller-identity
   gcloud auth list
   ```

#### Kubernetes Agent Not Starting

**Error:** `Agent failed to connect`

**Solution:**
1. Check Jenkins Kubernetes plugin configuration
2. Verify service account exists:
   ```bash
   kubectl get sa jenkins -n jenkins
   ```

3. Check agent pod logs:
   ```bash
   kubectl logs -n jenkins -l app=jenkins-agent
   ```

### Database Issues

#### Cannot Connect to Database

**Error:** `Connection refused` or `Timeout`

**Solution:**
1. Verify database exists:
   ```bash
   # AWS
   aws rds describe-db-instances --db-instance-identifier <instance-id>

   # GCP
   gcloud sql instances describe <instance-name>
   ```

2. Check security groups/firewall rules:
   - AWS: Verify security group allows connection
   - GCP: Verify firewall rule allows connection

3. Verify database is in private subnet
4. Check VPC peering (if applicable)

#### Database Copy Fails

**Error:** `pg_dump failed` or `mysqldump failed`

**Solution:**
1. Verify source database is accessible
2. Check credentials:
   ```bash
   # Test connection
   psql -h <host> -U <user> -d <database>
   mysql -h <host> -u <user> -p <database>
   ```

3. Verify destination database exists
4. Check disk space on destination
5. Review database logs for errors

### Environment Reset Issues

#### Reset Fails Partially

**Error:** Some resources destroyed, others not

**Solution:**
1. Check Terragrunt state:
   ```bash
   cd terragrunt/<cloud>/<env>
   terragrunt state list
   ```

2. Manually clean up orphaned resources
3. Re-run reset:
   ```bash
   ./scripts/env-reset.sh --target-env <env> --force
   ```

#### State Backup Missing

**Error:** Cannot restore from backup

**Solution:**
1. Check backup location:
   ```bash
   ls -la /tmp/env-reset-backup/
   ```

2. Use Terraform state directly:
   ```bash
   terragrunt state pull > state-backup.json
   ```

3. Restore from state:
   ```bash
   terragrunt state push state-backup.json
   ```

## Debugging Tips

### Enable Verbose Logging

**Terraform:**
```bash
export TF_LOG=DEBUG
terragrunt apply
```

**Terragrunt:**
```bash
terragrunt apply --terragrunt-log-level debug
```

**Kubernetes:**
```bash
kubectl get events --sort-by='.lastTimestamp' -n <namespace>
```

### Check Resource Status

**AWS:**
```bash
aws ec2 describe-instances --filters "Name=tag:Environment,Values=development"
aws eks describe-cluster --name <cluster-name>
```

**GCP:**
```bash
gcloud compute instances list --filter="labels.environment=development"
gcloud container clusters describe <cluster-name> --region <region>
```

### Validate Configuration

**Terraform:**
```bash
terragrunt validate
terragrunt plan
```

**Kubernetes:**
```bash
kubectl apply --dry-run=client -f <manifest>
kubectl diff -f <manifest>
```

**Isolation:**
```bash
./scripts/validate-isolation.sh
```

## Getting Help

1. Check logs first:
   - Terraform: `terraform.log`
   - Kubernetes: `kubectl logs`
   - Jenkins: Jenkins UI or pod logs

2. Validate configuration:
   - Run validation scripts
   - Check Terraform plan output

3. Review documentation:
   - [Architecture](ARCHITECTURE.md)
   - [Workflows](WORKFLOWS.md)
   - [Environments](ENVIRONMENTS.md)

4. Check cloud provider status:
   - AWS Service Health Dashboard
   - GCP Status Dashboard

