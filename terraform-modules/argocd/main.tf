terraform {
  required_providers {
    kubernetes = {
      source = "hashicorp/kubernetes"
    }

    helm = {
      source = "hashicorp/helm"
    }
  }
}
resource "kubernetes_namespace" "argocd" {
  metadata {
    name = var.namespace
  }
}

module "config" {
  source = "git::ssh://git@github.com/marlowsw/helm.git//argocd?ref=9d419864980aea8b59b2b19749019b1125195c86"
}

resource "helm_release" "argocd" {
  name       = "argocd"
  repository = module.config.chart.repository
  chart      = module.config.chart.name
  namespace  = kubernetes_namespace.argocd.metadata[0].name
  version    = module.config.chart.version
  values     = [module.config.values_yaml]
  atomic     = true
  timeout    = 600
}
