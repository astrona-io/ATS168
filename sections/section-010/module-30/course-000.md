# ConfigMaps And Secrets

An application needs settings: which mode to run in, which server to call, which password to use. Writing them into the container image means one image per environment, and a rebuild for every change. Kubernetes keeps settings outside the image instead, in two kinds of objects: ConfigMaps for ordinary settings and Secrets for sensitive values such as passwords and tokens.

This module shows how to create both, how a pod reads them as environment variables or as files, and what a Secret does and does not protect.

**KCNA link:** Kubernetes Fundamentals — Security

## What you will learn

After this module, you can:

- explain why configuration lives outside the container image;
- create a ConfigMap and hand its keys to a container with `env` and `envFrom`;
- create a Secret, and explain why base64 is an encoding, not encryption;
- mount a ConfigMap or a Secret as files, and say when a change reaches the container.

## How the module is laid out

**ConfigMaps** moves a setting out of the manifest into a ConfigMap and reads it as an environment variable. **Secrets** stores a token, decodes it again, and lists what really protects it. **Mount Configuration As Files** turns both into files and compares when files and variables see a change. A graded lab follows that part, and a knowledge check closes the module.

## Before you start

You should know Deployments and how to edit and apply a manifest. This module also builds on ideas from the Foundation courses:

- Passing environment variables to a container with `docker run -e`, from [Docker Fundamentals: Running Containers](https://github.com/astrona-io/ATS138).
- What environment variables are and how `env` and `printenv` show them, from [Linux Fundamentals: Text, Pipes And The Environment](https://github.com/astrona-io/ATS151).
- Key-value data in YAML and how data formats encode text, from [YAML & Config Fundamentals: Data Formats](https://github.com/astrona-io/ATS160).

## Your playground

Your playground is a kind cluster with one control plane node and one worker node. The namespace `starfleet` runs the Deployment `shuttle`: one busybox container that sleeps, so you can run commands in it. Its manifest sets one environment variable directly, `MODE=cruise`. No ConfigMap or Secret of yours exists yet.

Start your playground now and keep it running while you read:

<!-- astrona:playground -->
