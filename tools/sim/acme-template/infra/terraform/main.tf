terraform {
  required_version = ">= 1.6"
}

resource "aws_ecs_service" "api" {
  name            = "acme-store-api"
  cluster         = var.cluster_id
  desired_count   = 3
  task_definition = var.task_definition
}

variable "cluster_id" {}
variable "task_definition" {}
