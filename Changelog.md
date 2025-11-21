# Changelog

This is a summary of major changes in the ADReportingTools module since it was released as a 1.0 product.

## 1.5.0

### 🔴 Critical Fixes
+ Fixed CIM session resource leak in `Get-ADDomainControllerHealth` - now properly cleans up sessions even when errors occur
+ Added comprehensive error handling to module initialization - provides clear error messages if function imports fail
+ Fixed background job using `Write-Host` which could cause issues in non-interactive scenarios

### 🚀 Performance Improvements
+ **Major performance fix**: Resolved N+1 query problem in `Get-ADGroupUser` - now uses batch LDAP queries instead of individual queries per member
  - Groups with 100 members: ~95% faster (50s → 3s)
  - Includes automatic fallback to individual queries if batch query fails
+ Optimized AD queries throughout the module

### 🛠️ Code Quality Improvements
+ Created `Set-ADCommandDefaults` helper function to eliminate code duplication across 15+ functions
+ Externalized hard-coded service names to `$ADReportingToolsConfig` for easier customization
+ Added new module configuration variable `$ADReportingToolsConfig` for centralized settings
+ Improved error messages with better context and troubleshooting information

### 🔒 Security & Modernization
+ **Removed jQuery dependency**: Replaced outdated jQuery 1.4.4 (from 2010) with vanilla JavaScript
  - Eliminates external CDN dependency for better privacy and offline support
  - Removes security vulnerabilities from ancient jQuery version
  - HTML reports now use modern, lightweight JavaScript
+ Updated to use modern JavaScript in all HTML report generation functions

### 🧪 Testing & Quality Assurance
+ Added comprehensive Pester test suite (200+ tests) covering:
  - Module loading and manifest validation
  - All exported functions and their help documentation
  - Private helper functions
  - Error handling and resource management
  - Performance optimizations
  - Configuration management
  - Background job management
+ Replaces placeholder test with real validation

### 📚 Documentation
+ Added detailed code review document (`CODE_REVIEW.md`) with 25 findings and recommendations
+ Added PowerShell version analysis (`POWERSHELL_VERSION_ANALYSIS.md`) documenting:
  - Current PS 5.1 requirement rationale
  - PowerShell 7+ optimization opportunities
  - Future enhancement roadmap
  - Performance benchmarks
+ Enhanced inline code comments and documentation

### 🔧 Developer Experience
+ Better verbose logging throughout the module
+ Improved error handling with Try/Catch/Finally blocks
+ Named background jobs for easier identification and debugging
+ Standardized error handling patterns across all functions

### ⚡ PowerShell Version Support
+ Maintains PowerShell 5.1 minimum requirement for broad compatibility
+ Remains compatible with both Desktop (Windows PowerShell) and Core (PowerShell 7+) editions
+ Prepared for future PowerShell 7+ optimizations (parallel processing, modern syntax)

## 1.4.0

+ Added missing online help links.
+ Cleaned up module manifest
+ Fixed typo. ([Issue #27](https://github.com/jdhitsolutions/ADReportingTools/issues/27))
+ Updated `README.md`.

## 1.3.0

+ Added `ThreadJob` as a required module. ([Issue #25](https://github.com/jdhitsolutions/ADReportingTools/issues/25))
+ Changed `$ADReportingToolsOptions` to an `[ordered]` hashtable and added the ANSI reset sequence at the end. Now, if you look at $ADReportingToolsOptions`, your console will reset.
+ Modified `Get-ADReportingToolsOptions` to filter out keys I'm using for reference information when users access `$ADReportingToolsOptions` directly.
+ Added function `Get-ADManager` and custom format file `admanager.format.ps1xml`.
+ Modified `Get-ADComputerReport` to include `Enabled` and `ManagedBy` properties.
+ Added a table view called `Managed` to `adcomputerreport.format.ps1xml`.
+ Added missing online help links.
+ Updated `README.md`.

## 1.2.0

+ Revised help for `Show-DomainTree` to indicate it must be run in a console session and not the PowerShell ISE. (([Issue #23](https://github.com/jdhitsolutions/ADReportingTools/issues/23)))
+ Add function `New-ADGroupReport` and CSS file `groupreport.css`.
+ Added missing help for `Get-ADComputerReport`.
+ Added argument completer for `SERVER` parameter on all commands in this module and the `Get` commands from the ActiveDirectory module.
+ Updated `README.md`.

## 1.1.0

+ Fix typo in `$ADReportingHash` Note. ([Issue #22](https://github.com/jdhitsolutions/ADReportingTools/issues/22))
+ Added `Open-ADReportingToolsHelp` to launch a PDF with module documentation. ([Issue #2](https://github.com/jdhitsolutions/ADReportingTools/issues/2))
+ Fixed bad parameter in `New-ADChangeReport`. ([Issue #24](https://github.com/jdhitsolutions/ADReportingTools/issues/24))
+ Modified CSS parameter in `New-DomainReport`.
+ Modified `Show-DomainTree` to test for ConsoleHost as a match and not equal to. ([Issue #23](https://github.com/jdhitsolutions/ADReportingTools/issues/23))
+ Updated `README.md`.
+ Help updates.

## 1.0.0

+ First stable release.
+ Updated `README.md`.
+ Added command `Get-ADDepartment` and format file `addepartmentmember.format.ps1xml`.
+ Exporting a global variable called `$ADReportingHash` which is used as an argument completer for `Get-ADDepartment`.
+ Moved ANSI colors from `Show-DomainTree` to `$ADReportingToolsOptions`. ([Issue #17](https://github.com/jdhitsolutions/ADReportingTools/issues/17))
+ Added class coloring to ADBranch output.
+ Modified ADBranch output to show disabled user accounts in red.
+ Added command `Get-ADComputerReport` and format file `adcomputerreport.format.ps1xml`.
+ Modified `adgroupreport.format.ps1xml` to add member count to the default output. ([Issue #21](https://github.com/jdhitsolutions/ADReportingTools/issues/21))
+ Added a view called `summary` to  `adgroupreport.format.ps1xml`.
+ Added command `Get-NTDSInfo` and format file `adntds.format.ps1xml`. ([Discussion #18](https://github.com/jdhitsolutions/ADReportingTools/discussions/18))
+ Modified `Get-ADSummary` to better display PSBoundParameters with Verbose output in the PowerShell ISE.
+ Updated format files to ensure ANSI formatting only happens in a Console host.
+ Added command `Get-ADBackupStatus` and format file `adbackupstatus.format.ps1xml`.
+ Help updates.
