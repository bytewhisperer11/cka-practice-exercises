# Kubernetes Architecture Overview

This document provides a visual representation of the Kubernetes cluster architecture.

## Cluster Architecture Diagram

```mermaid
graph TB
    subgraph ControlPlane["Control Plane"]
        APIServer["API Server<br/>Port: 6443"]
        Scheduler["Scheduler"]
        ControllerManager["Controller Manager"]
        ETCD["etcd<br/>Data Store"]
        CloudController["Cloud Controller Manager"]
    end

    subgraph WorkerNodes["Worker Nodes"]
        Node1["Worker Node 1"]
        Node2["Worker Node 2"]
        Node3["Worker Node 3"]
    end

    subgraph Node1_Pods["Pod Runtime - Node 1"]
        Kubelet1["Kubelet"]
        CRI1["Container Runtime<br/>Docker/containerd"]
        Pod1["Pod 1"]
        Pod2["Pod 2"]
    end

    subgraph Node2_Pods["Pod Runtime - Node 2"]
        Kubelet2["Kubelet"]
        CRI2["Container Runtime<br/>Docker/containerd"]
        Pod3["Pod 3"]
        Pod4["Pod 4"]
    end

    subgraph Node3_Pods["Pod Runtime - Node 3"]
        Kubelet3["Kubelet"]
        CRI3["Container Runtime<br/>Docker/containerd"]
        Pod5["Pod 5"]
        Pod6["Pod 6"]
    end

    subgraph Networking["Networking & Storage"]
        CNI["CNI Plugin<br/>Pod Network"]
        ServiceProxy["kube-proxy<br/>Service Routing"]
        DNS["CoreDNS<br/>Service Discovery"]
    end

    subgraph Addons["Cluster Add-ons"]
        Ingress["Ingress Controller"]
        Monitor["Monitoring<br/>Prometheus"]
        Logging["Logging<br/>ELK/Loki"]
    end

    APIServer -->|manages| ETCD
    Scheduler -->|assigns pods| APIServer
    ControllerManager -->|reconciles| APIServer
    CloudController -->|manages cloud resources| APIServer

    APIServer -->|communicates| Kubelet1
    APIServer -->|communicates| Kubelet2
    APIServer -->|communicates| Kubelet3

    Kubelet1 -->|manages| CRI1
    Kubelet2 -->|manages| CRI2
    Kubelet3 -->|manages| CRI3

    CRI1 -->|runs| Pod1
    CRI1 -->|runs| Pod2
    CRI2 -->|runs| Pod3
    CRI2 -->|runs| Pod4
    CRI3 -->|runs| Pod5
    CRI3 -->|runs| Pod6

    ServiceProxy -->|routes| Pod1
    ServiceProxy -->|routes| Pod3
    ServiceProxy -->|routes| Pod5

    CNI -->|network| Pod1
    CNI -->|network| Pod2
    CNI -->|network| Pod3
    CNI -->|network| Pod4
    CNI -->|network| Pod5
    CNI -->|network| Pod6

    DNS -->|resolves| Kubelet1
    DNS -->|resolves| Kubelet2
    DNS -->|resolves| Kubelet3

    Ingress -->|routes traffic| ServiceProxy
    Monitor -->|scrapes| Kubelet1
    Logging -->|collects logs| Pod1

    style ControlPlane fill:#4A90E2,stroke:#2E5C8A,color:#fff
    style WorkerNodes fill:#50C878,stroke:#2E7D4E,color:#fff
    style Networking fill:#FFB84D,stroke:#8B6914,color:#fff
    style Addons fill:#A96FD9,stroke:#6B4C94,color:#fff
    style Node1_Pods fill:#E8F4F8
    style Node2_Pods fill:#E8F4F8
    style Node3_Pods fill:#E8F4F8
```

## Architecture Components

### Control Plane
- **API Server**: Central management component that exposes the Kubernetes API
- **Scheduler**: Assigns pods to worker nodes based on resource requirements
- **Controller Manager**: Runs controller processes that regulate the state of the cluster
- **etcd**: Distributed key-value store that stores all cluster data
- **Cloud Controller Manager**: Manages cloud-specific resources and integrations

### Worker Nodes
- **Kubelet**: Node agent that ensures containers run in pods
- **Container Runtime**: Engine that runs containers (Docker, containerd, etc.)
- **Pods**: Smallest deployable units in Kubernetes containing containers

### Networking & Storage
- **CNI Plugin**: Container Network Interface for pod-to-pod communication
- **kube-proxy**: Maintains network rules for service routing
- **CoreDNS**: Provides DNS-based service discovery

### Cluster Add-ons
- **Ingress Controller**: Manages external access to services
- **Monitoring**: Observability stack for metrics and alerts
- **Logging**: Centralized logging for cluster and application logs

## Communication Flow

1. User submits request to API Server
2. Scheduler determines optimal node placement
3. Kubelet on worker node receives pod specification
4. Container runtime creates and runs containers
5. kube-proxy manages network routing
6. CNI plugin configures pod networking
7. CoreDNS handles service discovery
