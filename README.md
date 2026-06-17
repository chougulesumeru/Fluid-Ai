# 🚀 K8s Demo App — Kubernetes + Jenkins CI/CD Pipeline

> A minimal, production-style application stack demonstrating containerization, deployment automation, observability, and live operational debugging on Kubernetes.

![Kubernetes](https://img.shields.io/badge/Kubernetes-326CE5?style=for-the-badge&logo=kubernetes&logoColor=white)
![Jenkins](https://img.shields.io/badge/Jenkins-D24939?style=for-the-badge&logo=jenkins&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-2496ED?style=for-the-badge&logo=docker&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?style=for-the-badge&logo=postgresql&logoColor=white)
![Node.js](https://img.shields.io/badge/Node.js-339933?style=for-the-badge&logo=node.js&logoColor=white)

---

## 📋 Table of Contents

- [✨ Overview](#-overview)
- [🏗️ Architecture](#️-architecture)
- [📦 Tech Stack](#-tech-stack)
- [📁 Project Structure](#-project-structure)
- [⚙️ Prerequisites](#️-prerequisites)
- [🚀 Quick Start](#-quick-start)
- [🔁 CI/CD Pipeline](#-cicd-pipeline)
- [🛡️ Reliability Feature — Probes](#️-reliability-feature--probes)
- [🔥 Failure Simulation & Debugging](#-failure-simulation--debugging)
- [🧪 Testing the App](#-testing-the-app)
- [⚖️ Tradeoffs & What I'd Improve](#️-tradeoffs--what-id-improve)
- [📜 Command Cheat Sheet](#-command-cheat-sheet)
- [🧹 Cleanup](#-cleanup)

---

## ✨ Overview

This project deploys a tiny **Node.js + Express API** backed by a **PostgreSQL database**, fully orchestrated on **Kubernetes (Minikube)**, with an automated **Jenkins CI/CD pipeline** that builds, tests, and deploys on every change.

It's intentionally simple on the frontend — there isn't one 😄 — because the whole point is to show off solid **infrastructure fundamentals**:

| 💡 Capability | ✅ Status |
|---|---|
| Containerized backend service | Done |
| Database dependency (PostgreSQL) | Done |
| End-to-end Kubernetes deployment | Done |
| Automated CI/CD with Jenkins | Done |
| Readiness & liveness probes | Done |
| Live failure injection + debugging | Done |

---

## 🏗️ Architecture

```
                    ┌─────────────┐
                    │   GitHub    │
                    └──────┬──────┘
                           │ push
                           ▼
                    ┌─────────────┐
                    │   Jenkins   │  🔧 build → test → deploy
                    └──────┬──────┘
                           │ docker build
                           ▼
                  ┌─────────────────┐
                  │  Minikube Docker │
                  └────────┬─────────┘
                           │ kubectl apply
                           ▼
        ┌──────────────────────────────────────┐
        │           Kubernetes Cluster           │
        │                                        │
        │   ┌────────────────┐   ┌────────────┐ │
        │   │  demo-app (x2)  │──▶│  postgres  │ │
        │   │  🩺 probes on   │   │  📦 1 pod  │ │
        │   └────────────────┘   └────────────┘ │
        │                                        │
        │   🔐 Secrets   🌐 NodePort Service     │
        └──────────────────────────────────────┘
```

**Flow:** code change → Jenkins triggers → Docker image built inside Minikube's Docker daemon → manifests applied → rolling update → smoke test → ✅ or automatic rollback.

---

## 📦 Tech Stack

| Layer | Tool |
|---|---|
| 🖥️ Backend | Node.js + Express |
| 🗄️ Database | PostgreSQL 15 |
| 🐳 Containers | Docker |
| ☸️ Orchestration | Kubernetes (Minikube) |
| 🔁 CI/CD | Jenkins (Declarative Pipeline) |
| 🔐 Secrets | Kubernetes Secrets |
| 🩺 Reliability | Readiness & Liveness Probes |

---

## 📁 Project Structure

```
k8s-demo-app/
├── 📄 app.js                  # Express API with /health, /ready, /users
├── 📄 package.json            # Node dependencies
├── 🐳 Dockerfile              # Container build instructions
├── 🚫 .dockerignore
├── 🔁 Jenkinsfile             # CI/CD pipeline definition
└── 📂 k8s/
    ├── namespace.yaml         # Isolated "demo" namespace
    ├── postgres-secret.yaml   # DB credentials (Secret)
    ├── postgres.yaml          # Postgres Deployment + Service
    ├── app-deployment.yaml    # App Deployment + Service + Probes
    └── db-init-job.yaml       # One-time DB seeding Job
```

---

## ⚙️ Prerequisites

Make sure these are installed before you start:

- 🐳 **Docker**
- ☸️ **Minikube**
- 🎛️ **kubectl**
- 🔁 **Jenkins** (running in Docker)

```bash
# Docker
sudo apt-get install docker.io -y

# Minikube
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube

# kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install kubectl /usr/local/bin/kubectl

# Jenkins
docker run -d --name jenkins -p 8080:8080 -p 50000:50000 \
  -v jenkins_home:/var/jenkins_home \
  -v /var/run/docker.sock:/var/run/docker.sock \
  jenkins/jenkins:lts
```

---

## 🚀 Quick Start

```bash
# 1️⃣ Start the cluster
minikube start --driver=docker --memory=4096 --cpus=2

# 2️⃣ Point Docker to Minikube's daemon
eval $(minikube docker-env)

# 3️⃣ Build the image
docker build -t demo-app:v1 .

# 4️⃣ Deploy everything
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/postgres-secret.yaml
kubectl apply -f k8s/postgres.yaml
kubectl rollout status deployment/postgres -n demo

kubectl apply -f k8s/db-init-job.yaml
kubectl wait --for=condition=complete job/db-init -n demo --timeout=60s

kubectl apply -f k8s/app-deployment.yaml
kubectl rollout status deployment/demo-app -n demo

# 5️⃣ Check it's alive 🎉
curl http://$(minikube ip):30080/health
```

---

## 🔁 CI/CD Pipeline

Powered by a **Jenkins Declarative Pipeline** (`Jenkinsfile`) with these stages:

| Stage | What happens |
|---|---|
| 1️⃣ Checkout | Pulls latest source from Git |
| 2️⃣ Build Docker Image | Builds + tags image inside Minikube's Docker |
| 3️⃣ Verify Image | Confirms image exists |
| 4️⃣ Deploy to Kubernetes | Applies manifests, waits for Postgres |
| 5️⃣ Update Image Tag | Rolls out the new app version |
| 6️⃣ Smoke Test | Hits `/health`, fails the build if it's not 200 |
| ♻️ Post: Failure | Auto rollback via `kubectl rollout undo` |

**To run it:** open Jenkins → `k8s-demo-pipeline` → **Build Now** → watch the stages turn green ✅ one by one.

---

## 🛡️ Reliability Feature — Probes

I chose **readiness & liveness probes** as the one reliability improvement to implement properly.

### 🩺 Liveness Probe
- Hits `/health` every 10s
- 3 failures in a row → **container is restarted**
- 🎯 Solves: app hangs/deadlocks silently

### ✅ Readiness Probe
- Hits `/ready`, which actually runs `SELECT 1` against Postgres
- If DB is unreachable → pod is **pulled out of load balancing**
- 🎯 Solves: traffic hitting a pod before its DB connection is ready

### ⚖️ Tradeoff
Probes add constant background traffic and require careful tuning of `initialDelaySeconds` — too aggressive and you get false restarts during normal startup; too lenient and broken pods stay in rotation longer than they should.

---

## 🔥 Failure Simulation & Debugging

> This is the heart of the project — breaking things on purpose, then methodically fixing them. 🕵️

### 💥 Inject the failure (bad DB password)
```bash
kubectl set env deployment/demo-app DB_PASSWORD=wrongpassword123 -n demo
```

### 👀 Observe the symptom
```bash
kubectl get pods -n demo -w
# READY column shows 0/1 — readiness probe is failing

curl http://$(minikube ip)/ready
# {"status":"not ready","db":"disconnected"}
```

### 🔍 Debug step-by-step
```bash
kubectl describe pod -l app=demo-app -n demo     # check Events
kubectl logs -l app=demo-app -n demo             # check application logs
kubectl exec -it <pod> -n demo -- printenv | grep DB_   # inspect env vars 🐛 found it!
kubectl get secret postgres-secret -n demo -o jsonpath='{.data.POSTGRES_PASSWORD}' | base64 -d
```

### 🛠️ Fix it
```bash
kubectl set env deployment/demo-app DB_PASSWORD- -n demo
kubectl get pods -n demo -w   # watch recovery 🎉
```

> 💬 **Key takeaway:** the readiness probe acted as a safety net — broken pods never received real traffic while the bug was being fixed.

---

## 🧪 Testing the App

```bash
MINIKUBE_IP=$(minikube ip)

curl http://$MINIKUBE_IP:30080/health   # 🩺 liveness check
curl http://$MINIKUBE_IP:30080/ready    # ✅ readiness + DB check
curl http://$MINIKUBE_IP:30080/users    # 📋 sample data from Postgres
```

---

## ⚖️ Tradeoffs & What I'd Improve

| 🔧 Simplification made | 🚀 Production-grade alternative |
|---|---|
| `emptyDir` storage for Postgres (data lost on restart) | `PersistentVolumeClaim` + real StorageClass |
| `imagePullPolicy: Never` + local Minikube Docker | Real registry (Docker Hub / ECR / GCR) |
| Jenkins running locally in Docker | Dedicated Jenkins server, proper RBAC, Vault-backed secrets |
| Single Postgres pod (single point of failure) | Managed DB or a Postgres Operator (e.g. CloudNativePG) |

---

## 📜 Command Cheat Sheet

```bash
# 🏁 Status checks
kubectl get all -n demo
kubectl get pods -n demo -w
kubectl describe pod -l app=demo-app -n demo
kubectl logs -l app=demo-app -n demo

# 🔁 Rollback
kubectl rollout undo deployment/demo-app -n demo
kubectl rollout history deployment/demo-app -n demo
```

---

## 🧹 Cleanup

```bash
kubectl delete namespace demo
minikube stop
```

---

<p align="center">
  Made with ☸️ Kubernetes, 🔁 Jenkins, and a healthy amount of intentional chaos 🔥
</p>
