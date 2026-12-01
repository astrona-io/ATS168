# Summary

Configuration lives outside the container image, so one image runs in every environment. A ConfigMap holds ordinary settings as string keys and values; a Secret holds sensitive values the same way, with its own kind so that access rules and encryption can treat it more strictly. Both belong to one namespace, and a pod can only use those in its own namespace.

A container reads a key as an environment variable with `configMapKeyRef` or `secretKeyRef`, or every key at once with `envFrom`. Variables are copied when the container starts, so a change needs a pod restart. Mounted as a volume, each key becomes a file; the kubelet updates mounted files about a minute after a change, except for keys mounted with `subPath`. Files keep secrets out of the environment, where child processes and crash reports can leak them. `immutable: true` locks an object against change.

The values of a Secret are base64-encoded, not encrypted. Anyone who can read the Secret, or create a pod that mounts it, can read the value. Real protection comes from RBAC, encryption at rest in etcd, and keeping secret values out of Git.

Key facts to remember:

- ConfigMap for settings, Secret for credentials; both are namespaced key-value objects.
- `env` with `configMapKeyRef` or `secretKeyRef` takes one key; `envFrom` takes all keys.
- Environment variables change only with a new pod; mounted files update in place.
- `base64 -d` reveals any Secret value. Base64 is an encoding, not encryption.
- A missing ConfigMap or Secret leaves a pod in `CreateContainerConfigError`.

<!-- astrona:playground:destroy -->
