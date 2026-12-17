#!/bin/bash

set -euo pipefail

exec > >(tee -a /var/log/gitlab-runner-bootstrap.log) 2>&1

echo "========================================"
echo "Starting AWS Backup GitLab Runner setup"
echo "========================================"

# ----------------------------------------
# Variables supplied by Terraform
# ----------------------------------------

AWS_REGION="${aws_region}"

RUNNER_SECRET_ARN="${runner_secret_arn}"

GITLAB_URL="${gitlab_url}"
GITLAB_HOST_IP="${gitlab_host_ip}"

RUNNER_NAMESPACE="${runner_namespace}"
JOB_NAMESPACE="${runner_job_namespace}"

# ----------------------------------------
# Install required packages
# ----------------------------------------

apt-get update

apt-get install -y \
    curl \
    jq \
    unzip \
    ca-certificates \
    gnupg \
    awscli

# ----------------------------------------
# Configure GitLab hostname 
# ----------------------------------------

GITLAB_HOST=$(echo "$GITLAB_URL" | sed -E 's#^https?://([^/:]+).*#\1#')

if ! grep -q "$GITLAB_HOST" /etc/hosts; then
    echo "$GITLAB_HOST_IP $GITLAB_HOST" >> /etc/hosts
fi

# ----------------------------------------
# Install GitLab CA certificate
# ----------------------------------------

GITLAB_CA_PEM_B64="${gitlab_ca_pem_b64}"

if [ -n "$GITLAB_CA_PEM_B64" ]; then
    echo "$GITLAB_CA_PEM_B64" | base64 -d \
      > /usr/local/share/ca-certificates/gitlab-minikube.crt

    update-ca-certificates

    echo "GitLab CA certificate installed"
else
    echo "WARNING: No GitLab CA certificate supplied"
fi

# ----------------------------------------
# Install K3s
# ----------------------------------------

echo "Installing K3s"

curl -sfL https://get.k3s.io | \
    INSTALL_K3S_EXEC="server --write-kubeconfig-mode 600" sh -

export KUBECONFIG=/etc/rancher/k3s/k3s.yaml

# Wait for Kubernetes
for i in $(seq 1 60); do
    if kubectl get nodes >/dev/null 2>&1; then
        break
    fi

    sleep 10
done

kubectl wait \
    --for=condition=Ready \
    node \
    --all \
    --timeout=300s

echo "K3s is ready"

# ----------------------------------------
# Install Helm
# ----------------------------------------

curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 \
    | bash

helm version

# ----------------------------------------
# Retrieve independent Runner token
# ----------------------------------------

echo "Retrieving backup Runner token"

SECRET_JSON=$(aws secretsmanager get-secret-value \
    --secret-id "$RUNNER_SECRET_ARN" \
    --region "$AWS_REGION" \
    --query SecretString \
    --output text)

RUNNER_TOKEN=$(echo "$SECRET_JSON" | jq -er '.GITLAB_RUNNER_TOKEN')

if [ -z "$RUNNER_TOKEN" ]; then
    echo "ERROR: Backup Runner token is empty"
    exit 1
fi

# ----------------------------------------
# Create namespaces
# ----------------------------------------

kubectl create namespace "$RUNNER_NAMESPACE" \
    --dry-run=client -o yaml | kubectl apply -f -

kubectl create namespace "$JOB_NAMESPACE" \
    --dry-run=client -o yaml | kubectl apply -f -

# ----------------------------------------
# Create Kubernetes Runner secret
# ----------------------------------------

kubectl create secret generic gitlab-runner-secret \
    --namespace "$RUNNER_NAMESPACE" \
    --from-literal=runner-token="$RUNNER_TOKEN" \
    --dry-run=client -o yaml | kubectl apply -f -

unset RUNNER_TOKEN
unset SECRET_JSON

# ----------------------------------------
# Create GitLab CA secret if provided
# ----------------------------------------

if [ -n "$GITLAB_CA_PEM_B64" ]; then
    printf '%s\n' "$GITLAB_CA_PEM_B64" | base64 -d | \
      kubectl create secret generic gitlab-ca \
        --namespace "$RUNNER_NAMESPACE" \
        --from-file="$${GITLAB_HOST}.crt=/dev/stdin" \
        --dry-run=client -o yaml | kubectl apply -f -
fi

# ----------------------------------------
# Create job namespace service account
# ----------------------------------------

kubectl create serviceaccount gitlab-runner \
    --namespace "$JOB_NAMESPACE" \
    --dry-run=client -o yaml | kubectl apply -f -

# ----------------------------------------
# Create Kubernetes executor permissions
# ----------------------------------------


cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: gitlab-runner-job-role
  namespace: $${JOB_NAMESPACE}
rules:
  - apiGroups: [""]
    resources:
      - pods
      - pods/attach
      - pods/exec
      - pods/log
      - secrets
      - services
      - events
    verbs:
      - create
      - delete
      - get
      - list
      - watch
      - update
      - patch
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: gitlab-runner-job-binding
  namespace: $${JOB_NAMESPACE}
subjects:
  - kind: ServiceAccount
    name: gitlab-runner-manager
    namespace: $${RUNNER_NAMESPACE}
roleRef:
  kind: Role
  name: gitlab-runner-job-role
  apiGroup: rbac.authorization.k8s.io
EOF

# ----------------------------------------
# Install GitLab Runner Helm chart
# ----------------------------------------

helm repo add gitlab https://charts.gitlab.io

helm repo update

cat > /opt/gitlab-runner-values.yml <<'VALUES'
${runner_values_yml}
VALUES

helm upgrade --install gitlab-runner gitlab/gitlab-runner \
    --namespace "$RUNNER_NAMESPACE" \
    --version "${runner_chart_version}" \
    --values /opt/runner-values.yml \
    --wait \
    --timeout 10m

# ----------------------------------------
# Wait for Runner manager
# ----------------------------------------

kubectl rollout status deployment/gitlab-runner \
    --namespace "$RUNNER_NAMESPACE" \
    --timeout=300s

echo "========================================"
echo "AWS Backup Runner installation complete"
echo "========================================"

kubectl get pods -n "$RUNNER_NAMESPACE"
kubectl get pods -n "$JOB_NAMESPACE"