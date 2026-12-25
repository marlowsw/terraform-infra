#!/bin/bash
set -eu
n=$1
host=$n.homelab.home
cat <<YAML
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: homelab-https
  namespace: $n
  annotations:
    cert-manager.io/cluster-issuer: homelab-ca
    nginx.ingress.kubernetes.io/backend-protocol: "$4"
    nginx.ingress.kubernetes.io/proxy-read-timeout: "3600"
    nginx.ingress.kubernetes.io/proxy-body-size: "100m"
spec:
  ingressClassName: nginx
  tls:
  - hosts: [$host]
    secretName: $n-homelab-tls
  rules:
  - host: $host
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: $2
            port: {number: $3}
YAML
