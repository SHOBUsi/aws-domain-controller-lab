# Azure to AWS translation

The original lab guide was written for Azure. This is how its terms map to what I used on AWS.

| Azure term | AWS equivalent used in this lab |
| --- | --- |
| Resource group | Tags (`Project = AD-Lab`) |
| Virtual network (VNet) | VPC |
| Network security group (NSG) | Security group |
| Azure virtual machine | EC2 instance |
| D2s_v3 (2 vCPU, 8 GiB) | An EC2 type with 2 vCPUs and 8 GiB |
| Admin username and password at creation | Key pair, used to decrypt the Administrator password |
| Dynamic to static private IP in the portal | Not needed: the primary private IP persists for the instance's life |
