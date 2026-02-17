locals {
  azs            = slice(data.aws_availability_zones.available.names, 0, var.az_count)
  use_nat_per_az = var.enable_nat_gateway && var.nat_ha
  use_nat_single = var.enable_nat_gateway && !var.nat_ha
  subnets_by_az = {
    for i, az in local.azs : az => {
      az           = az
      private_cidr = length(var.private_subnet_cidrs) > 0 ? var.private_subnet_cidrs[i] : cidrsubnet(var.vpc_cidr, 4, i)
      public_cidr  = length(var.public_subnet_cidrs) > 0 ? var.public_subnet_cidrs[i] : cidrsubnet(var.vpc_cidr, 8, i + 100)
    }
  }
}

data "aws_availability_zones" "available" {
  state = "available"
}

resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-vpc"
  })
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-igw"
  })
}

resource "aws_subnet" "public" {
  for_each = local.subnets_by_az

  vpc_id                  = aws_vpc.this.id
  availability_zone       = each.value.az
  cidr_block              = each.value.public_cidr
  map_public_ip_on_launch = true

  tags = merge(var.tags, {
    Name                                        = "${var.cluster_name}-public-${each.value.az}"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
    "kubernetes.io/role/elb"                    = "1"
  })
}

resource "aws_subnet" "private" {
  for_each = local.subnets_by_az

  vpc_id            = aws_vpc.this.id
  availability_zone = each.value.az
  cidr_block        = each.value.private_cidr

  tags = merge(var.tags, {
    Name                                        = "${var.cluster_name}-private-${each.value.az}"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
    "kubernetes.io/role/internal-elb"           = "1"
  })
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-public-rt"
  })
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

resource "aws_eip" "nat_single" {
  count = local.use_nat_single ? 1 : 0

  domain = "vpc"

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-nat-eip"
  })
}

resource "aws_nat_gateway" "single" {
  count = local.use_nat_single ? 1 : 0

  allocation_id = aws_eip.nat_single[0].id
  subnet_id     = values(aws_subnet.public)[0].id

  depends_on = [aws_internet_gateway.this]

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-nat"
  })
}

resource "aws_eip" "nat_per_az" {
  for_each = local.use_nat_per_az ? aws_subnet.public : {}

  domain = "vpc"

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-nat-eip-${each.key}"
  })
}

resource "aws_nat_gateway" "per_az" {
  for_each = local.use_nat_per_az ? aws_subnet.public : {}

  allocation_id = aws_eip.nat_per_az[each.key].id
  subnet_id     = each.value.id

  depends_on = [aws_internet_gateway.this]

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-nat-${each.key}"
  })
}

resource "aws_route_table" "private_single" {
  count = local.use_nat_per_az ? 0 : 1

  vpc_id = aws_vpc.this.id

  dynamic "route" {
    for_each = local.use_nat_single ? [1] : []
    content {
      cidr_block     = "0.0.0.0/0"
      nat_gateway_id = aws_nat_gateway.single[0].id
    }
  }

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-private-rt"
  })
}

resource "aws_route_table" "private_per_az" {
  for_each = local.use_nat_per_az ? aws_subnet.private : {}

  vpc_id = aws_vpc.this.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.per_az[each.key].id
  }

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-private-rt-${each.key}"
  })
}

resource "aws_route_table_association" "private_single" {
  for_each = local.use_nat_per_az ? {} : aws_subnet.private

  subnet_id      = each.value.id
  route_table_id = aws_route_table.private_single[0].id
}

resource "aws_route_table_association" "private_per_az" {
  for_each = local.use_nat_per_az ? aws_subnet.private : {}

  subnet_id      = each.value.id
  route_table_id = aws_route_table.private_per_az[each.key].id
}
