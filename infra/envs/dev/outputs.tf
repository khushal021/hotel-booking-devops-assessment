output "alb_dns_name" {
  value = module.ecs.alb_dns_name
}

output "rds_endpoint" {
  value = module.rds.rds_endpoint
}

output "ecs_cluster_name" {
  value = module.ecs.ecs_cluster_name
}
