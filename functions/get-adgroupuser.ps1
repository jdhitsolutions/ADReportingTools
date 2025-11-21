Function Get-ADGroupUser {
    [cmdletbinding()]
    [OutputType("ADGroupUser")]
    Param(
        [Parameter(Position = 0, Mandatory, HelpMessage = "Enter the name of an Active Directory group.", ValueFromPipelineByPropertyName, ValueFromPipeline)]
        [string]$Name,
        [Parameter(HelpMessage = "Specify a domain controller to query.")]
        [alias("dc", "domaincontroller")]
        [string]$Server,
        [Parameter(HelpMessage = "Specify an alternate credential.")]
        [alias("RunAs")]
        [PSCredential]$Credential
    )

    Begin {
        Write-Verbose "[$((Get-Date).TimeofDay) BEGIN  ] Starting $($myinvocation.mycommand)"
        #set some default parameter values
        $params = "Credential", "Server"

        ForEach ($param in $params) {
            if ($PSBoundParameters.ContainsKey($param)) {
                Write-Verbose "[$((Get-Date).TimeofDay) BEGIN  ] Adding 'Get-AD*:$param' to script PSDefaultParameterValues"
                $script:PSDefaultParameterValues["Get-AD*:$param"] = $PSBoundParameters.Item($param)
            }
        } #foreach
    } #begin

    Process {
        Write-Verbose "[$((Get-Date).TimeofDay) PROCESS] Getting members of $Name"
        $group = Get-ADGroup -Identity "$($Name)"
        if ($group) {
            $members = $group | Get-ADGroupMember -Recursive

            Write-Verbose "[$((Get-Date).TimeofDay) PROCESS] Found $($members.name.count) members in total."

            # Performance improvement: batch queries instead of N+1 individual queries
            $properties = 'PasswordLastSet', 'Description', 'Title', 'Displayname', 'Department'

            # Separate members by type for batch processing
            $userMembers = @($members | Where-Object { $_.objectclass -eq "user" })
            $computerMembers = @($members | Where-Object { $_.objectclass -eq "computer" })

            Write-Verbose "[$((Get-Date).TimeofDay) PROCESS] Found $($userMembers.count) users and $($computerMembers.count) computers"

            # Batch query all users at once
            $allUsers = @{}
            if ($userMembers.Count -gt 0) {
                Write-Verbose "[$((Get-Date).TimeofDay) PROCESS] Batch querying $($userMembers.Count) users"
                # Build filter for all users
                $userDNs = $userMembers.distinguishedname -join "' -or DistinguishedName -eq '"
                $userFilter = "DistinguishedName -eq '$userDNs'"

                Try {
                    Get-ADUser -LDAPFilter "(|$(($userMembers | ForEach-Object {"(distinguishedName=$($_.distinguishedname))"}) -join ''))" -Properties $properties | ForEach-Object {
                        $allUsers[$_.DistinguishedName] = $_
                    }
                }
                Catch {
                    Write-Warning "Batch user query failed, falling back to individual queries: $($_.Exception.Message)"
                    foreach ($user in $userMembers) {
                        Try {
                            $userData = Get-ADUser -Identity $user.distinguishedname -Properties $properties -ErrorAction Stop
                            $allUsers[$user.DistinguishedName] = $userData
                        }
                        Catch {
                            Write-Warning "Failed to get user $($user.distinguishedname): $($_.Exception.Message)"
                        }
                    }
                }
            }

            # Batch query all computers at once
            $allComputers = @{}
            if ($computerMembers.Count -gt 0) {
                Write-Verbose "[$((Get-Date).TimeofDay) PROCESS] Batch querying $($computerMembers.Count) computers"

                Try {
                    Get-ADComputer -LDAPFilter "(|$(($computerMembers | ForEach-Object {"(distinguishedName=$($_.distinguishedname))"}) -join ''))" -Properties $properties | ForEach-Object {
                        $allComputers[$_.DistinguishedName] = $_
                    }
                }
                Catch {
                    Write-Warning "Batch computer query failed, falling back to individual queries: $($_.Exception.Message)"
                    foreach ($computer in $computerMembers) {
                        Try {
                            $compData = Get-ADComputer -Identity $computer.distinguishedname -Properties $properties -ErrorAction Stop
                            $allComputers[$computer.DistinguishedName] = $compData
                        }
                        Catch {
                            Write-Warning "Failed to get computer $($computer.distinguishedname): $($_.Exception.Message)"
                        }
                    }
                }
            }

            # Output results in original order
            foreach ($member in $members) {
                $grpMember = $null

                if ($member.objectclass -eq "user") {
                    $grpMember = $allUsers[$member.distinguishedname]
                }
                elseif ($member.objectclass -eq "computer") {
                    $grpMember = $allComputers[$member.distinguishedname]
                }

                if ($grpMember) {
                    Write-Verbose "[$((Get-Date).TimeofDay) PROCESS] $($grpMember.distinguishedname)"
                    [pscustomobject]@{
                        PSTypeName        = "ADGroupUser"
                        DistinguishedName = $grpMember.DistinguishedName
                        Displayname       = $grpMember.Displayname
                        Name              = $grpMember.name
                        Title             = $grpMember.title
                        Department        = $grpMember.Department
                        Description       = $grpMember.Description
                        Enabled           = $grpMember.Enabled
                        PasswordLastSet   = $grpMember.PasswordLastSet
                        Group             = $group.DistinguishedName
                    }
                }
                else {
                    Write-Warning "Could not retrieve details for member: $($member.distinguishedname)"
                }
            } #foreach
        } #if group was found
        else {
            Write-Warning "Failed to find an Active Directory group called $Name"
        }
    } #process

    End {
        Write-Verbose "[$((Get-Date).TimeofDay) END    ] Ending $($myinvocation.mycommand)"
    } #end

} #close Get-ADGroupUser