
## (Subject of the documentation)

- **Issue:** https://github.com/JerzT/AzureLabEndpoints/issues/3
- **Category:** Endpoints
- **References:** https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/deploy/install-active-directory-domain-services--level-100-

---

#### Versions

| Version | Date       | Author |
| ------- | ---------- | ------ |
| 1.0     | YYYY-MM-DD | Piotr May |
|         |            |        |

---

#### Overview

Here we descripe how to setup and configure laps in windows server.

#### Implementation Details

### Prerequisites

1. Windows Server 2019 or later
2. Active Directory Domain Services (AD DS) installed
3. Server promoted to a Domain Controller (DC)
4. A single Organizational Unit (OU)

### Installation

#### Update the LAPS Schema

1. In PowerShell, run:

   `Update-LapsADSchema`

2. Confirm / accept all prompts when asked.

#### Grant Computer Objects Permission to Write Passwords

1. In PowerShell, run:

   `Set-LapsADComputerSelfPermission -Identity "OU={OU_name},DC={domain_part1},DC={domain_part2}"`

2. Synchronize replication across domain controllers:

   `repadmin /syncall /AdeP`

#### Configure the Group Policy Object (GPO)

1. Run `gpmc.msc` (Group Policy Management).

2. In the left pane, expand **Forest**, then **Domains**, and select your domain. Right-click the target **OU**, select **Create a GPO in this domain, and Link it here...**, and enter a name.

3. Right-click the newly created **GPO** and select **Edit** (Group Policy Management Editor).

4. In the left pane, navigate to: **Computer Configuration** > **Policies** > **Administrative Templates** > **System** > **LAPS**

5. Double-click **Configure password backup directory**. Select **Enabled**, set **Password backup directory** to **Active Directory**, and click **OK**.

6. Double-click **Password Settings**. Select **Enabled**, configure your password complexity, length, and age requirements, and click **OK**.

7. Double-click **Enable password encryption**. Select **Enabled** and click **OK** *(note: password encryption in Active Directory requires a KDS root key to be configured and active in the domain)*.

Additional Windows LAPS policy settings can also be configured here depending on your requirements.

### Expected Result

Once a new computer is joined to the domain, placed in the target OU, and Group Policy is updated (`gpupdate /force`), you can retrieve the generated password in PowerShell using:

`Get-LapsADPassword -Identity "PC01" -AsPlainText`

#### Code

No code needed for this.

#### Tests

For test check if machine in OU has access to laps password

#### Additional Information

