# Homelab private CA · 2026-12-25

## Live services

Use https://homepage.homelab.home, https://argocd.homelab.home, https://jellyfin.homelab.home and https://ai.homelab.home. The original NodePorts remain active. TLS terminates at ingress. Argo CD uses HTTPS upstream, the other backends use HTTP. The AI route goes to Open WebUI on ai-primary. Keep these services private. No public trust or external DNS is required.

The Rancher cluster runs cert-manager v1.21.0 and trust-manager v0.26.0. The existing Rancher UI issuer and Kubernetes API certificates are independent. Secondary RKE2 and OKD were unreachable and unchanged.

Step CA 0.31.0 runs as step on Rocky Linux VM 810 on nas1. The VM uses DHCP and ca-address.timer updates ca1.homelab.home every two minutes if needed. Check the static reverse record if the address changes. BIND delegates acme and ca1 to separate zones. The restricted controller TSIG can update only specified TXT records. Application records have 60-second TTLs and use three worker addresses. DNS rotation does not detect failed workers.

## Verification and deployment

Use admin with the Rancher local.yaml kubeconfig from the Terraform repo. Review dns.yaml against the deployed RKE2 chart before changing it. Match control-plane versions first. The initial mixed-version install hit a Helm conflict and the retry reinstalled CoreDNS, briefly interrupting lookups. Both replicas recovered. Keep the pre-change configuration for rollback.

1. Verify root.crt with openssl x509 -in root.crt -noout -fingerprint -sha256 against the independent fingerprint below. Distribute only the public certificate to trusted clients.
2. Restore BIND and CA first. Test curl --cacert root.crt https://ca.homelab.home/health and the ACME directory at /acme/acme/directory.
3. On the main cluster apply dns.yaml and verify resolution from a pod. Install trust-manager from oci://quay.io/jetstack/charts/trust-manager at 0.26.0 in cert-manager. Create ConfigMap homelab-root there from root.crt. Restore Secret homelab-dns-tsig in cert-manager from the BIND key with key tsig-secret containing the base64 TSIG string without a newline.
4. Apply policy.yaml before issuer.yaml. Apply bundle.yaml and monitor.yaml. Create namespace ai if absent. Label ai, homepage, jellyfin and argocd with homelab-trust=enabled. Apply apps.yaml once backend Services exist. Opt-in workloads must mount homelab-trust and read ca-certificates.crt to use the bundle.
5. Verify kubectl get clusterissuer, kubectl get certificates -A and kubectl get bundles.trust.cert-manager.io. Test with curl -fLsS from zero. The tls-test pilot uses nginx and route.sh tls-test probe 80 HTTP in its own namespace. Changing the pilot key to ECDSA P-256 resulted in revision 2 and the ingress served the EC key. Production renewals are scheduled for February 23, 2027. Prometheus evaluates issuer availability and 14-day expiry warnings. Notification delivery has not been tested.
6. New names require reviewing the CA allowlist, admission policy, DNS alias, TSIG grants and ingress. Keep issuer permissions separate for each additional cluster.

Root SHA-256 41:D6:5E:98:B1:88:BC:1E:72:C0:E0:E5:41:7B:99:2F:3C:F2:0A:A0:68:22:49:2F:EA:D7:3C:59:A0:49:E2:C4. Replace the intermediate well before December 25, 2031 and the root before December 25, 2041.

## Rollback

Use the original links. Remove the four new A record sets and increment the zone serial before reloading BIND. After the TTL, remove only resources in apps.yaml. Retain TLS Secrets until rollback is confirmed. Remove the private issuer after retiring all its Certificates. Remove monitor.yaml, bundle.yaml and policy.yaml when unused. Leave existing cert-manager and Rancher certificates intact. Restore the original CoreDNS settings through RKE2 HelmChartConfig in a maintenance window and test service discovery. Remove homelab-root-ca.crt from the platform trust anchors and refresh system trust after moving all clients. Keep the recovery files. Never destroy the VM to roll back an ingress.
