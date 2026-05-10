output "load_balancer_dns" {
  value = aws_lb.muchtodo_alb.dns_name
}
