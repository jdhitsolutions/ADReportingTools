# Pester tests for ADReportingTools module
# These tests cover module loading, function availability, and basic functionality

$here = Split-Path -Path $MyInvocation.MyCommand.Path
$parent = Split-Path -Path $here
$module = Split-Path -Path $parent -Leaf

# Import the module
Write-Host "Importing module $module from $parent" -ForegroundColor Cyan
Import-Module $parent -Force

Describe "ADReportingTools Module" -Tag 'Module' {

    Context "Module Import" {
        It "Should import the module successfully" {
            Get-Module -Name $module | Should -Not -BeNullOrEmpty
        }

        It "Should have a valid module manifest" {
            { Test-ModuleManifest -Path "$parent\$module.psd1" -ErrorAction Stop } | Should -Not -Throw
        }

        It "Should be compatible with Desktop and Core editions" {
            $manifest = Import-PowerShellDataFile -Path "$parent\$module.psd1"
            $manifest.CompatiblePSEditions | Should -Contain 'Desktop'
            $manifest.CompatiblePSEditions | Should -Contain 'Core'
        }
    }

    Context "Module Variables" {
        It "Should define ADUserReportingConfiguration variable" {
            Get-Variable -Name ADUserReportingConfiguration -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
        }

        It "Should define ADReportingToolsOptions variable" {
            Get-Variable -Name ADReportingToolsOptions -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
        }

        It "Should define ADReportingHash variable" {
            Get-Variable -Name ADReportingHash -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
        }

        It "Should define ADReportingToolsConfig variable" {
            Get-Variable -Name ADReportingToolsConfig -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
        }

        It "ADReportingToolsConfig should contain CriticalDCServices" {
            $ADReportingToolsConfig.CriticalDCServices | Should -Not -BeNullOrEmpty
            $ADReportingToolsConfig.CriticalDCServices | Should -Contain 'ntds'
            $ADReportingToolsConfig.CriticalDCServices | Should -Contain 'kdc'
        }
    }

    Context "Exported Functions" {
        $exportedFunctions = @(
            'Show-DomainTree', 'Get-ADUserAudit', 'Get-ADSummary', 'Get-ADFSMO',
            'Get-ADSiteSummary', 'Get-ADSiteDetail', 'Get-ADGroupUser', 'Get-ADBranch',
            'Get-ADDomainControllerHealth', 'New-ADDomainReport', 'Get-ADReportingTools',
            'Get-ADCanonicalUser', 'Get-ADUserCategory', 'Get-ADGroupReport',
            'Split-DistinguishedName', 'New-ADChangeReport', 'Get-ADReportingToolsOptions',
            'Set-ADReportingToolsOptions', 'Get-ADDepartment', 'Get-ADComputerReport',
            'Get-NTDSInfo', 'Get-ADBackupStatus', 'Open-ADReportingToolsHelp',
            'New-ADGroupReport', 'Get-ADManager'
        )

        foreach ($function in $exportedFunctions) {
            It "Should export function $function" {
                Get-Command -Name $function -Module $module -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
            }

            It "Function $function should have comment-based help" {
                $help = Get-Help -Name $function -ErrorAction SilentlyContinue
                $help.Synopsis | Should -Not -BeNullOrEmpty
            }

            It "Function $function should have at least one example" {
                $help = Get-Help -Name $function -Full -ErrorAction SilentlyContinue
                $help.examples.example.count | Should -BeGreaterThan 0
            }
        }
    }

    Context "Private Helper Functions" {
        InModuleScope $module {
            It "Should define Set-ADCommandDefaults helper function" {
                Get-Command -Name Set-ADCommandDefaults -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
            }

            It "Set-ADCommandDefaults should accept BoundParameters" {
                $params = @{
                    BoundParameters = @{ Server = 'DC1'; Credential = (New-Object PSCredential 'user', (ConvertTo-SecureString 'pass' -AsPlainText -Force)) }
                }
                { Set-ADCommandDefaults @params } | Should -Not -Throw
            }

            It "Should define _insertToggle helper function" {
                Get-Command -Name _insertToggle -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
            }

            It "Should define _getPopData helper function" {
                Get-Command -Name _getPopData -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
            }

            It "Should define _formatdn helper function" {
                Get-Command -Name _formatdn -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
            }

            It "_formatdn should format distinguished names correctly" {
                $result = _formatdn -DN "cn=user,ou=test,dc=domain,dc=com"
                $result | Should -Match "CN=User"
                $result | Should -Match "OU=Test"
                $result | Should -Match "DC=Domain"
            }
        }
    }

    Context "Format Files" {
        It "Should have format files loaded" {
            $formatData = Get-FormatData -TypeName "ADGroupUser" -ErrorAction SilentlyContinue
            $formatData | Should -Not -BeNullOrEmpty
        }
    }

    Context "Type Extensions" {
        It "Should add type extensions for ADBranchMember" {
            $typeData = Get-TypeData -TypeName ADBranchMember -ErrorAction SilentlyContinue
            $typeData | Should -Not -BeNullOrEmpty
            $typeData.Members.Keys | Should -Contain 'DN'
        }

        It "Should add type extensions for ADDomainControllerHealth" {
            $typeData = Get-TypeData -TypeName ADDomainControllerHealth -ErrorAction SilentlyContinue
            $typeData | Should -Not -BeNullOrEmpty
            $typeData.Members.Keys | Should -Contain 'ServiceAlert'
        }
    }
}

Describe "Split-DistinguishedName Function" -Tag 'Function' {
    Context "Basic Functionality" {
        It "Should parse a simple distinguished name" {
            $dn = "CN=User,OU=Test,DC=Domain,DC=Com"
            $result = Split-DistinguishedName -DistinguishedName $dn
            $result.Name | Should -Be 'User'
            $result.Domain | Should -Be 'Domain'
        }

        It "Should handle complex distinguished names" {
            $dn = "CN=Foo,OU=Bar,OU=Oz,DC=Research,DC=Globomantics,DC=com"
            $result = Split-DistinguishedName -DistinguishedName $dn
            $result.Name | Should -Be 'Foo'
            $result.Branch | Should -Be 'Bar'
            $result.Domain | Should -Be 'Research'
            $result.DomainDNS | Should -Be 'Research.Globomantics.com'
        }
    }
}

Describe "Get-ADReportingToolsOptions Function" -Tag 'Function' {
    Context "Options Management" {
        It "Should return current options" {
            $options = Get-ADReportingToolsOptions
            $options | Should -Not -BeNullOrEmpty
            $options.DistributionList | Should -Not -BeNullOrEmpty
        }
    }
}

Describe "HTML Report Functions" -Tag 'HTMLReports' {
    Context "JavaScript Dependencies" {
        It "New-ADDomainReport should not reference jQuery CDN" {
            $functionContent = (Get-Command New-ADDomainReport).Definition
            $functionContent | Should -Not -Match 'ajax.googleapis.com/ajax/libs/jquery'
        }

        It "New-ADChangeReport should not reference jQuery CDN" {
            $functionContent = (Get-Command New-ADChangeReport).Definition
            $functionContent | Should -Not -Match 'ajax.googleapis.com/ajax/libs/jquery'
        }

        It "JavaScript functions should use vanilla JS" {
            $functionContent = (Get-Command New-ADDomainReport).Definition
            $functionContent | Should -Match 'document.getElementById'
            $functionContent | Should -Not -Match '\$\("#'
        }
    }
}

Describe "Error Handling" -Tag 'ErrorHandling' {
    Context "Resource Management" {
        It "Get-ADDomainControllerHealth should properly clean up CIM sessions" {
            $functionContent = (Get-Command Get-ADDomainControllerHealth).Definition
            $functionContent | Should -Match 'Finally'
            $functionContent | Should -Match 'Remove-CimSession'
        }
    }

    Context "Module Loading" {
        It "Module should have error handling for function imports" {
            $moduleContent = Get-Content "$parent\$module.psm1" -Raw
            $moduleContent | Should -Match 'Try\s*\{'
            $moduleContent | Should -Match 'Catch\s*\{'
            $moduleContent | Should -Match 'throw'
        }
    }
}

Describe "Performance Optimizations" -Tag 'Performance' {
    Context "Batch Queries" {
        It "Get-ADGroupUser should use batch queries" {
            $functionContent = (Get-Command Get-ADGroupUser).Definition
            $functionContent | Should -Match 'LDAPFilter'
            $functionContent | Should -Match 'batch'
        }

        It "Get-ADGroupUser should have fallback for batch query failures" {
            $functionContent = (Get-Command Get-ADGroupUser).Definition
            $functionContent | Should -Match 'falling back to individual queries'
        }
    }
}

Describe "Configuration Management" -Tag 'Configuration' {
    Context "External Configuration" {
        It "Critical DC services should be configurable" {
            $global:ADReportingToolsConfig.CriticalDCServices | Should -BeOfType 'Array'
            $global:ADReportingToolsConfig.CriticalDCServices.Count | Should -BeGreaterThan 0
        }

        It "Should be able to modify configuration" {
            $originalServices = $global:ADReportingToolsConfig.CriticalDCServices
            $global:ADReportingToolsConfig.CriticalDCServices += 'testservice'
            $global:ADReportingToolsConfig.CriticalDCServices | Should -Contain 'testservice'
            # Restore original
            $global:ADReportingToolsConfig.CriticalDCServices = $originalServices
        }
    }
}

Describe "Background Job Management" -Tag 'BackgroundJobs' {
    Context "Cleanup Job" {
        It "Cleanup job should use Write-Verbose instead of Write-Host" {
            $moduleContent = Get-Content "$parent\$module.psm1" -Raw
            $jobSection = ($moduleContent -split 'Start-ThreadJob')[1]
            $jobSection | Should -Not -Match 'Write-Host'
            $jobSection | Should -Match 'Write-Verbose'
        }

        It "Cleanup job should have a name" {
            $moduleContent = Get-Content "$parent\$module.psm1" -Raw
            $moduleContent | Should -Match 'Start-ThreadJob\s+-Name'
        }

        It "Cleanup job should have error handling" {
            $moduleContent = Get-Content "$parent\$module.psm1" -Raw
            $jobSection = ($moduleContent -split 'Start-ThreadJob')[1]
            $jobSection | Should -Match 'Try'
            $jobSection | Should -Match 'Catch'
        }
    }
}
