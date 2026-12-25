# Deployment walkthrough

- [How the pieces fit together](#how-the-pieces-fit-together)
- [Phase 1: Prepare the network](#phase-1-prepare-the-network)
- [Phase 2: Launch the EC2 instance](#phase-2-launch-the-ec2-instance)
- [Phase 3: Connect with Remote Desktop](#phase-3-connect-with-remote-desktop)
- [Phase 4: Install the AD DS role](#phase-4-install-the-ad-ds-role)
- [Phase 5: Promote the server](#phase-5-promote-the-server)
- [Phase 6: Verify the domain controller](#phase-6-verify-the-domain-controller)
- [Phase 7: Shut down and control costs](#phase-7-shut-down-and-control-costs)

## How the pieces fit together

| Component | Role in this lab |
| --- | --- |
| VPC | My private network inside AWS. Everything else lives in it. |
| Subnet | A slice of the VPC's address range where DC01 sits. |
| Internet gateway | The door between the VPC and the internet. Without it, RDP cannot reach the server. |
| Route table | Sends internet-bound traffic (`0.0.0.0/0`) to the internet gateway. |
| Security group | The firewall around DC01. It allows RDP (port 3389) only from my own IP address. |
| EC2 instance | The virtual machine itself (DC01). |
| Key pair | Used to decrypt the auto-generated Administrator password. |

## Phase 1: Prepare the network

**Goal:** a VPC with a public subnet that can be reached from the internet, and a firewall that only lets me in.

1. Open **VPC** in the AWS Console and confirm the region in the top-right corner.
2. Create a VPC named `AD-Lab-VPC` with a public subnet and an internet gateway.
3. Open the subnet's route table and confirm it has a route `0.0.0.0/0` → `igw-...`.
4. Create a security group named `DC01-SG` in this VPC with one inbound rule: type **RDP**, port **3389**, source **My IP**.

**Why it matters:** port 3389 is heavily scanned by attackers. Restricting it to my own IP instead of `0.0.0.0/0` keeps RDP from being exposed to the whole internet.

> The route table also had a route to a prefix list (`pl-...`) through a VPC endpoint. This is an S3 gateway endpoint created by the VPC wizard. It is free and unrelated to RDP, so I left it alone.

## Phase 2: Launch the EC2 instance

**Goal:** create the Windows Server 2022 virtual machine inside `AD-Lab-VPC`.

1. Go to **EC2 → Launch instance**.
2. Name it `DC01` and add the tag `Project = AD-Lab` to group the lab's resources.
3. Choose the **Windows** tile and select **Microsoft Windows Server 2022 Base**.
4. Choose an instance type with 2 vCPUs and 8 GiB of RAM. Very small types would struggle with Active Directory.
5. Create a new key pair (RSA, `.pem`) and save it safely. It downloads only once.
6. Under **Network settings**, select `AD-Lab-VPC` and a public subnet, set **Auto-assign public IP** to **Enable**, and choose the existing `DC01-SG` security group.
7. Set storage to 50 GiB gp3, which leaves headroom for the AD database, logs and updates.
8. Click **Launch instance** and wait for the state to show **Running** with all status checks passed.

> **Azure difference:** Azure asks for an admin username and password at creation. AWS generates a password for the built-in Administrator account, which you decrypt with the key pair in Phase 3.

## Phase 3: Connect with Remote Desktop

**Goal:** log in to DC01 as Administrator.

1. In EC2, select DC01 and click **Connect → RDP client → Get password**.
2. Upload the `.pem` file and click **Decrypt password**. Note the username, password and public IPv4 address.
3. On my PC, open **Remote Desktop Connection**, enter the public IP and log in as `Administrator`.

If it does not connect, test the port from your PC:

```powershell
Test-NetConnection -ComputerName <public-ip> -Port 3389
```

If `TcpTestSucceeded` is `False`, see [RDP could not connect](troubleshooting.md#rdp-could-not-connect).

## Phase 4: Install the AD DS role

**Goal:** add the AD DS software. This does not yet make the server a domain controller.

1. In Server Manager, click **Manage → Add Roles and Features**.
2. Choose **Role-based or feature-based installation** and select DC01 from the server pool.
3. Tick **Active Directory Domain Services**, accept the additional features, and click through to **Install**.
4. When the installation finishes, a yellow warning flag appears in Server Manager.

## Phase 5: Promote the server

**Goal:** create a new forest and domain, with DC01 as the first domain controller.

1. Click the yellow flag and choose **Promote this server to a domain controller**.
2. Select **Add a new forest** and enter the root domain name `corp.lab.local`.
3. Keep **DNS server** and **Global Catalog** ticked, and set a Directory Services Restore Mode (DSRM) password. Record it safely.
4. Accept the DNS delegation warning if it appears. It is normal for a new domain with no parent DNS zone.
5. Confirm the NetBIOS name and keep the default database, log and SYSVOL paths.
6. Review the summary, let the prerequisites check run, and click **Install**. The server restarts automatically.

The first boot is slow, and the login changes to `DOMAIN\Administrator`, where `DOMAIN` is the NetBIOS name from step 5. See [Troubleshooting](troubleshooting.md#stuck-on-group-policy-client-after-the-restart).

## Phase 6: Verify the domain controller

**Goal:** prove the domain and DNS are working.

1. Run these in PowerShell on DC01, or use [Verify-DC.ps1](../scripts/Verify-DC.ps1):

   ```powershell
   Get-ADDomain
   Get-DnsClientServerAddress -AddressFamily IPv4
   dcdiag /q
   ```

2. Open **Server Manager → Tools → Active Directory Users and Computers** and confirm the domain and its default containers are present.

| Check | Expected result |
| --- | --- |
| `Get-ADDomain` | Shows `corp.lab.local` |
| DNS server list | Includes the DC's own private IP or `127.0.0.1` |
| `dcdiag /q` | Prints nothing when every test passes |

## Phase 7: Shut down and control costs

**Goal:** stop DC01 without losing anything.

1. In Windows, choose **Start → Power → Shut down**. This shuts AD and DNS down cleanly.
2. In the Shutdown Event Tracker, select **Other (Planned)** and continue.
3. In the EC2 console, confirm the state shows **Stopped**. If it stays on **Running** for more than a few minutes, use **Instance state → Stop instance**.

| Item | After stop and start |
| --- | --- |
| Disk contents (Windows, AD, DNS, settings) | Kept |
| Private IP address | Kept |
| Public IP address | Changes, so use the new one for RDP |
| Administrator password | Unchanged |

What can still cost money while the instance is stopped (approximate, varies by region):

- **EBS volume:** the 50 GiB disk, roughly $4 to $5 per month.
- **Elastic IP:** about $0.005 per hour while allocated. I did not create one.
- **NAT gateway:** around $30 or more per month if the VPC wizard created one. Delete it if it is not needed.
- **Snapshots:** a small monthly charge, if taken.

> **Do not choose Terminate.** It permanently deletes the instance and, by default, its root disk, which would destroy the domain controller.
