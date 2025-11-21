Function Get-ADDomainControllerHealth {
    [cmdletbinding()]
    [OutputType("ADDomainControllerHealth")]
    Param(
        [Parameter(HelpMessage = "Specify a domain controller to query for a list of domain controllers.")]
        [alias("dc", "domaincontroller")]
        [string]$Server,
        [Parameter(HelpMessage = "Specify an alternate credential. This will be used to query the domain and all domain controllers.")]
        [alias("RunAs")]
        [PSCredential]$Credential
    )
    Begin {
        Write-Verbose "[$((Get-Date).TimeofDay) BEGIN  ] Starting $($myinvocation.mycommand)"

        #set some default parameter values using helper function
        Set-ADCommandDefaults -BoundParameters $PSBoundParameters

    } #begin

    Process {
        Write-Verbose "[$((Get-Date).TimeofDay) PROCESS] Getting a list of all domain controllers"
        $dcs = Get-ADDomainController -Filter *
        Foreach ($dc in $dcs) {
            Write-Verbose "[$((Get-Date).TimeofDay) PROCESS] Getting health detail for $($dc.hostname)"

            #create a temporary cimSession
            $tmpCS = $null
            $c = $null
            $seclog = $null
            $services = $null
            $os = $null

            Try {
                Write-Verbose "[$((Get-Date).TimeofDay) PROCESS] Creating a temporary CIMSession"
                $tmpCS = New-CimSession -ComputerName $dc.name -ErrorAction Stop

                Try {
                    $cimParam = @{
                        CimSession = $tmpCS
                        Classname  = ""
                        Property   = ""
                    }

                    #get additional information via CIM
                    $cimParam["Classname"] = "win32_logicaldisk"
                    $cimParam["filter"] = "deviceid='c:'"
                    $cimParam["Property"] = "Freespace", "Size"
                    Write-Verbose "[$((Get-Date).TimeofDay) PROCESS] Getting free space on C:"
                    $c = Get-CimInstance @cimParam

                    $cimParam["Classname"] = "win32_NTEventLogFile"
                    $cimParam["filter"] = "logfilename='security'"
                    $cimParam["Property"] = "FileSize", "MaxFileSize"
                    Write-Verbose "[$((Get-Date).TimeofDay) PROCESS] Getting security log percent used"
                    $seclog = Get-CimInstance @cimParam

                    $cimParam["Classname"] = "win32_service"
                    # Use configuration for service names instead of hard-coding
                    $serviceFilter = ($ADReportingToolsConfig.CriticalDCServices | ForEach-Object { "name='$_'" }) -join ' or '
                    $cimParam["filter"] = $serviceFilter
                    $cimParam["Property"] = "Displayname", "Name", "State", "ProcessID", "StartMode", "Started"
                    Write-Verbose "[$((Get-Date).TimeofDay) PROCESS] Getting critical service status"
                    $services = Get-CimInstance @cimParam | ForEach-Object {
                        #create a custom typed object for each service
                        $h = [ordered]@{
                            PSTypename   = "ADDomainControllerService"
                            Computername = $dc.hostname
                        }
                        foreach ($p in $cimParam.property) {
                            $h.Add($p, $_.$p)
                        }
                        New-Object -TypeName psobject -Property $h
                    }

                    $cimParam["Classname"] = "win32_operatingsystem"
                    $cimParam.remove("filter")
                    $cimParam["Property"] = "LastBootUpTime", "TotalVisibleMemorySize", "FreePhysicalMemory"
                    Write-Verbose "[$((Get-Date).TimeofDay) PROCESS] Getting uptime and memory utilization"
                    $os = Get-CimInstance @cimParam
                }
                Catch {
                    Write-Warning "Failed to gather information from $($dc.name) via CIM. $($_.Exception.message)"
                }
                Finally {
                    #Always remove the temporary cimsession
                    if ($tmpCS) {
                        Write-Verbose "[$((Get-Date).TimeofDay) PROCESS] Removing the temporary CIMSession"
                        $tmpCS | Remove-CimSession
                    }
                }
            }
            Catch {
                Write-Warning "Failed to create a temporary CIMSession to $($dc.name). $($_.Exception.message)"
            }

            #create a custom object - only if we successfully gathered data
            if ($c -and $seclog -and $os) {
                [pscustomobject]@{
                    PSTypename        = "ADDomainControllerHealth"
                    Hostname          = $dc.hostname
                    IPAddress         = $dc.IPv4Address
                    OperatingSystem   = $dc.OperatingSystem
                    Uptime            = (New-TimeSpan -Start $os.LastBootUpTime -End (Get-Date))
                    PctFreespace      = [math]::Round(($c.Freespace / $c.Size) * 100, 2)
                    PctFreeMemory     = [math]::Round(($os.FreePhysicalMemory / $os.TotalVisibleMemorySize) * 100, 2)
                    PctSecurityLog    = [math]::Round( ($seclog.filesize / $seclog.MaxFileSize) * 100, 2 )
                    Services          = $Services
                    Roles             = $dc.OperationMasterRoles
                    IsGlobalCatalog   = $dc.IsGlobalCatalog
                    IsReadOnly        = $dc.IsReadOnly
                    DistinguishedName = $dc.ComputerObjectDN
                }
            }
            else {
                Write-Warning "Skipping $($dc.hostname) due to incomplete data collection."
            }
        } #foreach DC

    } #process

    End {
        Write-Verbose "[$((Get-Date).TimeofDay) END    ] Ending $($myinvocation.mycommand)"

    } #end

} #close Get-ADDomainControllerHealth

