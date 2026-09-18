# CKA Practice Exercises

This repository contains a curated set of hands-on practice exercises to help you master the skills required for the Certified Kubernetes Administrator (CKA) exam. It includes practical, scenario-based labs, troubleshooting tasks, and cluster management exercises covering core exam domains such as workloads, networking, storage, and security.

## Repository Structure

The repository is organized into a series of standalone Markdown files for straightforward navigation. As this is an evolving resource, new exercises will continue to be added over time:

* **`CKA_Practice_Exercise_*.md`**: These numbered files contain the core practice scenarios, tasks, and cluster management challenges. 
* **`LICENSE`**: The licensing information governing the use and distribution of this repository.
* **`README.md`**: This documentation file.

## Prerequisites

To get the most out of these practice exercises, you should have the following setup:
* Access to a running Kubernetes cluster (e.g., using `minikube`, `kind`, or a multi-node `kubeadm` setup).
* The `kubectl` command-line tool installed and configured with the correct context to communicate with your cluster.
* A terminal-based text editor (like Vim or Nano) configured on your system, as rapid YAML editing is a critical skill for the exam.

## How to Use This Guide

1. Clone this repository to your local workstation or your dedicated practice server.
2. Work through the exercise files sequentially, starting from `CKA_Practice_Exercise_1.md` onwards.
3. Read each scenario carefully, noting any specific constraints (e.g., specific namespaces, node assignments, or resource limits).
4. Attempt to solve the task on your cluster using imperative `kubectl` commands where possible to save time, falling back to declarative YAML manifests when necessary.
5. Validate your work using `kubectl get` and `kubectl describe` to ensure the resources are running exactly as requested in the exercise prompt.
6. Periodically pull the latest changes from this repository to access newly added practice exercises.

## License

Please refer to the `LICENSE` file included in the root directory for information regarding the terms of use and distribution for these materials.
