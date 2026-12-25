# Windows Server 2022 Domain Controller on AWS

A hands-on lab by Soriful Islam Shoaib: building an Active Directory domain controller on an AWS EC2 instance, from an empty VPC to a verified domain.

## What I did

- Built the AWS network: VPC, subnet, internet gateway, route table and security group.
- Launched a Windows Server 2022 instance (`DC01`) and connected over Remote Desktop, with RDP allowed only from my own IP.
- Installed Active Directory Domain Services and promoted the server to the first domain controller of a new forest, `corp.lab.local`.
- Verified the domain and DNS, then stopped the instance to save cost.
- Translated a lab guide written for Azure into its AWS equivalents along the way.

## Architecture

```mermaid
flowchart LR
    PC["My PC"] -->|"RDP, TCP 3389"| IGW["Internet gateway"]
    subgraph VPC["AD-Lab-VPC"]
        IGW --> SG
        subgraph Subnet["Public subnet (0.0.0.0/0 to internet gateway)"]
            subgraph SG["DC01-SG: RDP from my IP only"]
                DC["DC01<br/>Windows Server 2022<br/>AD DS + DNS<br/>10.0.128.10"]
            end
        end
    end
```

## Environment

| Item | Value |
| --- | --- |
| Cloud provider | AWS |
| VPC | `AD-Lab-VPC` |
| Security group | `DC01-SG` |
| Instance | `DC01`, m7i-flex.large (2 vCPU, 8 GiB RAM) |
| Operating system | Windows Server 2022 Base |
| Disk | 50 GiB gp3 |
| Private IP | `10.0.128.10` |
| Domain | `corp.lab.local` |

## Documentation

| Document | Contents |
| --- | --- |
| [Walkthrough](docs/walkthrough.md) | The full build in seven phases |
| [Troubleshooting](docs/troubleshooting.md) | Problems I hit, their causes and fixes |
| [Azure to AWS](docs/azure-to-aws.md) | How the Azure terms in the guide map to AWS |
| [Verify-DC.ps1](scripts/Verify-DC.ps1) | The verification commands as one script |

## Key takeaways

- Cloud networking has several layers. When a connection fails, test them in order instead of guessing.
- Leave Windows on DHCP and let AWS manage the private address.
- A domain controller must use itself for DNS, and its first boot after promotion is slow.
- After promotion, logins change from local accounts to domain accounts.
- Stopping instances and watching for hidden costs keeps a lab cheap.

## Next steps

- [ ] Create organizational units, users and groups
- [ ] Join a second machine to the domain
- [ ] Configure Group Policy
- [ ] Take an EBS snapshot of DC01 as a backup

> This is a learning lab, not a production design. It uses a single domain controller with a public IP address.
