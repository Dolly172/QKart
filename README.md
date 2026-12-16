# QKart - MERN Stack DevOps Deployment

A full-stack e-commerce application deployed on AWS with an automated DevOps workflow.

## Technologies Used

- **Frontend:** React.js
- **Backend:** Node.js, Express.js
- **Database:** NeDB
- **Containerization:** Docker, Docker Compose
- **Cloud:** AWS EC2, VPC, Application Load Balancer
- **Infrastructure as Code:** Terraform
- **Configuration Management:** Ansible
- **CI/CD:** Jenkins
- **Container Orchestration:** Kubernetes (K3s)
- **Web Server / Reverse Proxy:** Nginx

## DevOps Implementation

- Terraform provisions AWS infrastructure.
- Docker containerizes the frontend and backend.
- Ansible manages server services and performs application health checks.
- Jenkins automates the CI/CD pipeline.
- Kubernetes deploys and manages application containers.
- AWS Application Load Balancer routes external traffic to the application.

## Ansible - Configuration and Health Checks

Ansible is used to manage and verify the QKart EC2 server.

### Automated tasks

- Ensures Docker, K3s and Jenkins services are running and enabled.
- Checks Kubernetes node readiness.
- Verifies frontend availability.
- Verifies backend API availability.

### Project structure

```text
ansible/
|-- inventory.ini
|-- qkart-server.yml
```

### Run Ansible

Execute on the EC2 instance:

```bash
cd ~/qkart-ansible
ansible-playbook -i inventory.ini qkart-server.yml
```

The current lab uses a local Ansible connection on a single EC2 instance. A multi-server setup can use SSH-based remote inventory.

## Application Health Checks

- Frontend: `http://EC2_PUBLIC_IP:30798/`
- Backend API: `http://EC2_PUBLIC_IP:30798/api/v1/products`

## Repository

GitHub: https://github.com/Dolly172/QKart