# Troubleshooting

The problems I ran into while building the lab, and how I handled each one.

## RDP could not connect

**Symptom:** Remote Desktop showed "can't connect to the remote computer".

**Cause:** port 3389 was unreachable. The fault can be at any layer of the network path.

**Fix:** check each layer in order.

1. The instance is running and its status checks have passed.
2. A public IP is assigned.
3. The security group allows RDP from my *current* IP.
4. The subnet's route table has `0.0.0.0/0` pointing to an `igw-...`.
5. The network ACL allows the traffic.
6. My own network is not blocking outbound RDP.

Test the port from your PC:

```powershell
Test-NetConnection -ComputerName <public-ip> -Port 3389
```

If `TcpTestSucceeded` is `False`, start with the network path before looking inside Windows.

## Static IP instructions did not apply

**Symptom:** the lab guide said to set a static IP, but its steps were Azure-specific and warned against changing it inside Windows.

**Cause:** in Azure the address is changed in the portal. In AWS, the primary private IP stays with the instance for its whole life, even across stop and start.

**Fix:** I left Windows on DHCP and recorded the private IP from the EC2 console as the DC's permanent address.

## Stuck on "Group Policy Client" after the restart

**Symptom:** after promotion, the screen showed "Please wait for the Group Policy Client" for a long time.

**Cause:** the first boot as a domain controller starts AD, DNS and Group Policy for the first time, which is slow.

**Fix:** I waited 10 to 15 minutes without rebooting. Passing EC2 status checks confirmed that the instance was up.

## Old login failed

**Symptom:** the local Administrator login did not work as before.

**Cause:** when a server is promoted to the first domain controller, its local Administrator account becomes a domain account.

**Fix:** I logged in as `DOMAIN\Administrator`, using the same password as before. Replace `DOMAIN` with the domain's NetBIOS name.

## Unfamiliar Shutdown Event Tracker

**Symptom:** Windows asked for a reason before shutting down.

**Cause:** this is a standard Windows Server logging prompt.

**Fix:** I selected **Other (Planned)**.

## Lab guide written for Azure

**Symptom:** service names and steps did not match the AWS Console.

**Fix:** I mapped each Azure term to its AWS equivalent. See [Azure to AWS](azure-to-aws.md).
