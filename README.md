# Azure Virtual Network Peering Infrastructure

This repository contains Terraform configuration files for deploying Azure infrastructure focused on **Virtual Network Peering** – enabling seamless communication between multiple isolated virtual networks (vnet1 and vnet2).

## Virtual Network Peering Overview

Virtual Network Peering is the primary focus of this infrastructure. It enables two Azure virtual networks to connect and communicate as if they were part of a single network, while maintaining network isolation.

### What is VNet Peering?

VNet Peering allows resources in peered virtual networks to communicate with each other at low latency and high bandwidth using Microsoft's backbone infrastructure. The traffic between VMs in peered networks travels through Microsoft's private backbone network, not through the public internet.

### Key Benefits

- **Low Latency**: Direct connectivity through Azure backbone
- **High Bandwidth**: No bandwidth throttling between peered VNets
- **Private Communication**: Traffic doesn't traverse the public internet
- **Transparent**: Appears seamless to applications and resources
- **Cross-Subscription**: Can peer VNets across different Azure subscriptions
- **Regional**: Supports VNet peering within the same region

## VNet Peering Configuration

### Peering Setup

This infrastructure implements **bidirectional peering** between two virtual networks:

```
vnet1 (10.0.0.0/16) ⟷ vnet2 (10.1.0.0/16)
```

Two separate peering connections are created:
- **vnet1-to-vnet2**: Allows vnet1 to initiate communication to vnet2
- **vnet2-to-vnet1**: Allows vnet2 to initiate communication to vnet1

### Peering Configuration in Code

The peering configuration is defined in `vm.tf` using a local list structure for maintainability:

```hcl
locals {
  peerings = [
    {
      name   = "vnet1-to-vnet2"
      source = 0      # references vnet[0] (vnet1)
      target = 1      # references vnet[1] (vnet2)
    },
    {
      name   = "vnet2-to-vnet1"
      source = 1      # references vnet[1] (vnet2)
      target = 0      # references vnet[0] (vnet1)
    }
  ]
}
```

The peering resource uses this configuration to establish bidirectional connectivity:

```hcl
resource "azurerm_virtual_network_peering" "peer" {
  count = length(local.peerings)
  name  = local.peerings[count.index].name
  
  resource_group_name          = azurerm_resource_group.rg.name
  virtual_network_name         = azurerm_virtual_network.vnet[local.peerings[count.index].source].name
  remote_virtual_network_id    = azurerm_virtual_network.vnet[local.peerings[count.index].target].id
}
```

## Network Architecture

```
Resource Group (infra-rg) in Canada Central
│
├── Virtual Network 1 (vnet1: 10.0.0.0/16)
│   ├── Subnet 1 (10.0.0.0/24)
│   ├── VM 1 (vm-1) - IP: 10.0.0.x
│   ├── Network Interface 1
│   └── Bastion Subnet (10.0.1.0/27)
│
├── [VNET PEERING] ⟷ Bidirectional Communication
│
└── Virtual Network 2 (vnet2: 10.1.0.0/16)
    ├── Subnet 2 (10.1.0.0/24)
    ├── VM 2 (vm-2) - IP: 10.1.0.x
    └── Network Interface 2

After Peering:
- VM1 (10.0.0.x) can reach VM2 (10.1.0.x) directly
- VM2 (10.1.0.x) can reach VM1 (10.0.0.x) directly
```

## How Peering Works

### Communication Flow

1. **VM1 (in vnet1)** sends traffic destined for **10.1.0.x** (subnet in vnet2)
2. Azure network stack checks the route table and finds a peering connection
3. Traffic is routed through the **vnet1-to-vnet2 peering** connection
4. Traffic arrives at **VM2 (in vnet2)** directly via Azure backbone
5. Return traffic uses the **vnet2-to-vnet1 peering** connection

### Peering States

The peering resources transition through these states during deployment:

- **Initiated**: First peering direction is created
- **Connected**: Both peering directions are established
- **Active**: Bidirectional communication is fully operational

### Network Security with Peering

Even though peered networks are connected, network isolation is maintained through:

- **Network Security Groups (NSGs)**: Can be applied per subnet to control traffic
- **User-Defined Routes (UDRs)**: Allow custom routing policies
- **Firewall Rules**: Resources can still enforce application-level security

## Supporting Infrastructure

While VNet peering is the primary focus, the following supporting resources enable complete functionality:

### Virtual Machines

Two Ubuntu 22.04 LTS VMs are deployed to test peering:
- **VM1**: Deployed in vnet1, subnet1 (10.0.0.x)
- **VM2**: Deployed in vnet2, subnet2 (10.1.0.x)

Both VMs are configured with:
- **Size**: Standard_D2_v3
- **OS**: Canonical Ubuntu 22.04 LTS
- **Admin User**: testadmin
- **Environment Tag**: staging

### Azure Bastion Host

Provides secure shell access to VMs without exposing public IPs:
- **Location**: Deployed in vnet1's AzureBastionSubnet (10.0.1.0/27)
- **SKU**: Standard (supports advanced features)
- **Features Enabled**:
  - Copy/paste from client to VM
  - File copy between client and VM
  - Shareable links for temporary access
  - Tunneling for RDP and SSH

### File Structure

- **vm.tf**: Contains the core peering configuration with `azurerm_virtual_network_peering` resources and the peering locals. Also includes VM, network interface, and Bastion definitions.
- **main.tf**: Defines resource group, virtual networks, and subnets that are prerequisites for peering
- **provider.tf**: Azure provider configuration (azurerm ~> 4.8.0)
- **variables.tf**: Input variables for customizing network configuration
- **terraform.tfvars**: Variable assignments (Canada Central region, infra-rg resource group)
- **backend.tf**: Configures remote state storage in Azure Storage
- **backend.sh**: Setup script for initializing backend resources

## Deployment Guide

### Prerequisites

- Terraform >= 1.9.0
- Azure CLI configured with appropriate credentials
- Azure subscription with permissions to create VNets, VMs, and peering connections
- (Optional) Azure storage account for remote state management

### Step 1: Initialize Backend Storage (First Time Only)

The backend setup script creates Azure Storage resources for Terraform state:

```bash
bash backend.sh
```

Creates:
- Resource group: `tfstate-infra`
- Storage account: `infra<random>`
- Blob container: `tfstate`

### Step 2: Initialize Terraform

```bash
terraform init
```

This downloads the required Azure provider and configures the remote backend.

### Step 3: Review Deployment Plan

```bash
terraform plan -out=tfplan
```

This shows:
- 2 virtual networks (vnet1, vnet2)
- 2 subnets (subnet1, subnet2)
- 2 network interfaces
- 2 virtual machines
- **2 peering connections** (vnet1-to-vnet2, vnet2-to-vnet1)
- 1 Bastion host with public IP

### Step 4: Deploy Infrastructure

```bash
terraform apply tfplan
```

Terraform will:
1. Create resource group in Canada Central
2. Create both virtual networks with their address spaces
3. Create subnets
4. Deploy VMs
5. **Establish VNet peering connections**
6. Configure Bastion host

### Step 5: Verify Peering Status

After deployment, verify peering connections are active:

```bash
# List peering connections
az network vnet peering list --resource-group infra-rg --vnet-name vnet1

# Check detailed peering status
az network vnet peering show --resource-group infra-rg --vnet-name vnet1 --name vnet1-to-vnet2
```

Expected output should show:
- `peeringState: "Connected"`
- `allowVirtualNetworkAccess: true`
- `allowForwardedTraffic: false`

## Testing VNet Peering

### Accessing VMs via Bastion

1. Navigate to Azure Portal
2. Find the Bastion Host (bastion_host)
3. Click "Connect"
4. Enter credentials:
   - Username: testadmin
   - Password: (from vm.tf configuration)

### Testing Connectivity Between VMs

Once connected to VM1:

```bash
# Get VM2's private IP (should be 10.1.0.x)
ping 10.1.0.x

# Test SSH connectivity to VM2
ssh testadmin@10.1.0.x

# Verify peering is routing traffic
traceroute 10.1.0.x
```

Expected results:
- Ping should succeed (low latency)
- SSH should connect without errors
- Traceroute should show direct path through peering

## Network Configuration

### VNet Peering Topology

| Component | vnet1 | vnet2 |
|-----------|-------|-------|
| Address Space | 10.0.0.0/16 | 10.1.0.0/16 |
| Subnet | 10.0.0.0/24 | 10.1.0.0/24 |
| Peering From | — | vnet1-to-vnet2 |
| Peering To | vnet2-to-vnet1 | — |

### Peering Configuration Details

Both peering connections are configured with:
- **allowVirtualNetworkAccess**: true (enables communication)
- **allowForwardedTraffic**: false (direct peering only)
- **allowGatewayTransit**: false (no gateway transit)
- **useRemoteGateways**: false (no remote gateway usage)

### Variables

| Variable | Default | Purpose |
|----------|---------|---------|
| `resource_group_name` | `infra-rg` | Container for all peered resources |
| `location` | `canadacentral` | Azure region for peering |
| `vnet_name` | [vnet1, vnet2] | Virtual networks to peer |
| `subnet_name` | [subnet1, subnet2] | Subnets within peered networks |

### Bastion Configuration

Additional resources supporting peering infrastructure:

| Resource | Configuration |
|----------|---------------|
| Bastion Subnet | AzureBastionSubnet in vnet1 (10.0.1.0/27) |
| Bastion Host | Standard SKU with all features enabled |
| Public IP | Static Standard SKU |

## Managing VNet Peering

### Adding More Peering Connections

To add additional peering connections:

1. Update the `locals.peerings` list in `vm.tf`:
```hcl
locals {
  peerings = [
    {
      name   = "vnet1-to-vnet2"
      source = 0
      target = 1
    },
    {
      name   = "vnet2-to-vnet1"
      source = 1
      target = 0
    },
    # Add new peering here
    {
      name   = "vnet1-to-vnet3"
      source = 0
      target = 2  # if vnet3 is added
    }
  ]
}
```

2. Add the new virtual network in `variables.tf` and `main.tf`
3. Run `terraform plan` to review changes
4. Apply with `terraform apply`

### Modifying Peering Properties

To change peering settings (e.g., enable forwarded traffic):

```hcl
resource "azurerm_virtual_network_peering" "peer" {
  count = length(local.peerings)

  name = local.peerings[count.index].name

  resource_group_name       = azurerm_resource_group.rg.name
  virtual_network_name      = azurerm_virtual_network.vnet[local.peerings[count.index].source].name
  remote_virtual_network_id = azurerm_virtual_network.vnet[local.peerings[count.index].target].id

  # Modify these properties as needed:
  allow_virtual_network_access = true
  allow_forwarded_traffic      = true  # Enable if needed
  allow_gateway_transit        = false
  use_remote_gateways         = false
}
```

### Removing Peering Connections

To remove a peering connection:

1. Remove the entry from `locals.peerings`
2. Run `terraform plan` to verify deletion
3. Apply with `terraform apply`

Terraform will destroy the corresponding `azurerm_virtual_network_peering` resource.

## Troubleshooting VNet Peering

### Peering shows "Initiated" status

If peering is stuck in "Initiated":
- Verify both virtual networks exist
- Check that resource group permissions are correct
- Ensure bidirectional peering is configured

```bash
# Debug command
az network vnet peering show --resource-group infra-rg --vnet-name vnet1 --name vnet1-to-vnet2
```

### VMs cannot communicate despite peering

1. **Check peering state**:
```bash
az network vnet peering show --resource-group infra-rg --vnet-name vnet1 --name vnet1-to-vnet2 --query 'peeringState'
```

2. **Verify VM network configuration**:
```bash
# Inside VM1
ip route  # Check if 10.1.0.0/16 appears in routing table
```

3. **Test connectivity**:
```bash
# Inside VM1
ping 10.1.0.x  # Should work if peering is active
```

### Peering deletion fails

Ensure no routes or security policies reference the peering connection before deleting.

## Cleanup

To remove all infrastructure including peering connections:

```bash
terraform destroy
```

Confirm when prompted. This will:
1. Remove peering connections
2. Delete virtual machines
3. Delete virtual networks and subnets
4. Remove Bastion host and public IP
5. Delete resource group

**Note**: Remote state in Azure Storage is not automatically deleted. To clean up:

```bash
# List storage accounts
az storage account list --resource-group tfstate-infra

# Delete the storage account if no longer needed
az storage account delete --resource-group tfstate-infra --name <storage-account-name>
```

## Advanced Peering Concepts

### Peering vs VPN vs ExpressRoute

| Feature | VNet Peering | Site-to-Site VPN | ExpressRoute |
|---------|--------------|-----------------|--------------|
| Latency | Ultra-low | Medium | Low to Medium |
| Bandwidth | No limit | ~1.25 Gbps | Up to 100 Gbps |
| Connectivity | Azure to Azure | On-premises to Azure | On-premises to Azure |
| Encryption | Azure backbone | IPSec | Managed by provider |
| Cost | Low | Per GB | Fixed + per Mbps |
| Use Case | Inter-VNet | Hybrid | Enterprise connectivity |

### Peering with Network Policies

Network Security Groups (NSGs) still apply to peered networks:

```hcl
# Example NSG rule allowing inter-VNet traffic
resource "azurerm_network_security_rule" "allow_peering" {
  name                        = "AllowPeeringTraffic"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "10.1.0.0/16"  # vnet2 address space
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.rg.name
  network_security_group_name = azurerm_network_security_group.nsg.name
}
```

### Peering Use Cases

1. **Multi-tier Applications**: Separate presentation, business, and data tiers into different VNets with peering
2. **Microservices**: Isolate microservice components while enabling direct communication
3. **Disaster Recovery**: Maintain failover VNets in different regions (requires global peering)
4. **Development/Staging Isolation**: Keep development and production environments separate but connected
5. **Partner Integration**: Securely peer with partner organization's VNets

## Performance Considerations

### Bandwidth

- VNet peering has **no bandwidth limits**
- Traffic between peered networks is routed through Azure backbone
- No throttling or QoS restrictions

### Latency

- Sub-millisecond latency for peered VNets in the same region
- Slightly higher for cross-region peering (global VNet peering)
- Comparable to same-VNet latency

### Scalability

- Single VNet can peer with up to **500 VNets** (with some limits)
- No additional infrastructure required as peering scales
- Terraform's count approach scales efficiently for management

## Important Notes

### Security Considerations for Peering

⚠️ **Important**: While peering provides network connectivity, security must still be enforced:

1. **Network Isolation Still Applies**:
   - NSGs control traffic at subnet level
   - Resources still require credentials to authenticate
   - Application-level security remains essential

2. **Best Practices**:
   - Use Azure Key Vault for secrets (not plain text passwords)
   - Implement NSG rules to restrict traffic between VNets to only what's needed
   - Enable Azure Monitor to log peering traffic
   - Use managed identities instead of passwords for service-to-service communication
   - Enable Azure DDoS Standard protection if needed

3. **Credential Management**:
   - Current configuration stores admin password in plain text (**not recommended for production**)
   - Replace with Key Vault integration:
   ```hcl
   admin_password = data.azurerm_key_vault_secret.vm_password.value
   ```

### Regional Peering Limitations

- **Same-Region Peering**: All features available, no charges for outbound traffic
- **Global Peering** (cross-region): Supported but incurs data transfer charges
- **Current Setup**: Uses Canada Central (same region for both VNets)

### Peering Gateway Transit

The current configuration has `allow_gateway_transit = false`. To enable:
- Use if you need VNet1 traffic to route through a VPN gateway in VNet2
- Requires one peering to have `allow_gateway_transit = true`
- Other peering must have `use_remote_gateways = true`

## Remote State Management

Terraform state is stored remotely in Azure Storage (configured in `backend.tf`):

- **Resource Group**: `tfstate-infra`
- **Storage Account**: `infra32512`
- **Container**: `tfstate`
- **State File**: `dev.terraform.tfstate`

Remote state allows:
- Team collaboration without file conflicts
- State locking to prevent concurrent modifications
- State backup and recovery
- Integration with CI/CD pipelines

### State File Security

- State files contain sensitive data (admin passwords, resource IDs)
- Ensure storage account has:
  - Restricted access permissions
  - HTTPS only enabled
  - Strong authentication
  - Audit logging enabled

## Contributing

When modifying peering configuration:

1. **Test Locally First**:
   ```bash
   terraform plan -out=tfplan
   ```

2. **Review the Plan** carefully, especially:
   - Peering state changes
   - Network address space modifications
   - NSG or routing policy updates

3. **Create a Feature Branch**:
   ```bash
   git checkout -b feature/peering-updates
   ```

4. **Update Documentation**: Add comments explaining peering changes

5. **Test Connectivity** after applying:
   ```bash
   # From VM1, test VM2 connectivity
   ping 10.1.0.x
   ```

6. **Submit Pull Request** with detailed description of peering changes

## Monitoring Peering Health

### Key Metrics to Monitor

```bash
# Check peering connection status regularly
az network vnet peering list --resource-group infra-rg --vnet-name vnet1 --query "[].peeringState"

# Monitor traffic between peered networks
az monitor metrics list --resource vnet1 --namespace microsoft.network/virtualnetworks
```

### Azure Monitor Integration

Enable monitoring for:
- Peering state changes
- Network packet loss
- Latency between VNets
- Data transfer rates
- NSG deny events

## Support & Resources

For more information about VNet peering:

- [Azure VNet Peering Documentation](https://learn.microsoft.com/en-us/azure/virtual-network/virtual-network-peering-overview)
- [Terraform Azure VNet Peering](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/virtual_network_peering)
- [VNet Peering Constraints and Limits](https://learn.microsoft.com/en-us/azure/virtual-network/virtual-network-peering-overview#constraints-for-peering)
- [Azure CLI VNet Peering Commands](https://learn.microsoft.com/en-us/cli/azure/network/vnet/peering)

### Common Questions

**Q: What is the cost of VNet peering?**
A: Same-region peering is free. Cross-region (global) peering charges data transfer fees (~$0.02/GB).

**Q: Can I peer VNets across subscriptions?**
A: Yes, cross-subscription peering is supported in Terraform using remote_virtual_network_id with full resource ID.

**Q: Is peering transitive?**
A: No. If VNet1 peers with VNet2, and VNet2 peers with VNet3, VNet1 cannot directly reach VNet3 without explicit peering.

**Q: Can I change peering settings after creation?**
A: Yes, most settings can be modified except the peering direction. Use `terraform apply` to update.
