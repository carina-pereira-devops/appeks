resource "helm_release" "prometheus_stack" {
  name       = "prometheus-stack"
  repository = "https://prometheus-community.github.io/helm-charts"
  chart      = "kube-prometheus-stack"
  version    = "51.2.0"
  namespace  = kubernetes_namespace.observability.metadata[0].name
  timeout    = 600

  values = [
    "${file("${path.module}/values.yaml")}"
  ]

  set {
    name  = "prometheus.service.type"
    value = "LoadBalancer"
  }

  set {
    name  = "grafana.service.type"
    value = "LoadBalancer"
  }

  set {
    name  = "grafana.adminPassword"
    value = "admin123"
  }

  depends_on = [kubernetes_namespace.observability]
}

resource "kubernetes_namespace" "observability" {
  metadata {
    annotations = {
      name = "observability"
    }

    labels = {
      application = "observability"
    }

    name = "observability"
  }
}

resource "kubernetes_namespace" "app" {
  metadata {
    annotations = {
      name = "app"
    }

    labels = {
      application = "python-app"
    }

    name = "app"
  }
}
