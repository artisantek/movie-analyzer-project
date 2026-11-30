############################
# NAT Gateways
############################

locals {
  nat_subnets = var.single_nat_gateway ? { "0" = aws_subnet.public["0"] } : aws_subnet.public
}

resource "aws_eip" "nat" {
  for_each = local.nat_subnets
  domain   = "vpc"

  tags = merge(var.tags, { Name = "${var.name}-nat-eip-${each.key}" })
}

resource "aws_nat_gateway" "nat" {
  for_each = local.nat_subnets

  allocation_id = aws_eip.nat[each.key].id
  subnet_id     = each.value.id

  depends_on = [aws_internet_gateway.igw]

  tags = merge(var.tags, { Name = "${var.name}-nat-${each.key}" })
} 