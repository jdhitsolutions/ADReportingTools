#private helper functions

# private helper function to insert javascript code into my html
function _insertToggle {
    [cmdletbinding()]
    #The text to display, the name of the div, the data to collapse, and the heading style
    #the div Id needs to be alphanumeric text
    Param(
        [Parameter(Mandatory)]
        [string]$Text,
        [string]$div,
        [object[]]$Data,
        [ValidateSet('H1','H2','H3','H4','H5','H6')]
        [string]$Heading = "H2",
        [switch]$NoConvert
    )

    $out = [System.Collections.Generic.list[string]]::New()
    $safeDiv = if (-Not $div) { $Text } else { $div }

    #Ensure div IDs are predictable and HTML-safe to avoid injection
    $safeDiv = [regex]::Replace($safeDiv, "[^A-Za-z0-9_\-]", "_")
    $encodedText = [System.Net.WebUtility]::HtmlEncode($Text)

    $out.add("<a href='javascript:toggleDiv(\"$safeDiv\");' title='click to collapse or expand this section'><$Heading>$encodedText</$Heading></a><div id=\"$safeDiv\">")
    if ($NoConvert) {
        $out.Add($Data)
    }
    else {
        $out.Add($($Data | ConvertTo-Html -Fragment))
    }
    $out.Add("</div>")
    $out
}

Function _getPopData {
    [cmdletbinding()]
    param([string]$Identity)

    if ([string]::IsNullOrWhiteSpace($Identity)) {
        throw [System.ArgumentException]::new("Identity cannot be null or empty.", "Identity")
    }

    try {
        $adObject = Get-ADObject -Identity $identity -ErrorAction Stop
    }
    catch {
        throw
    }

    switch ($adObject.objectclass) {
        'user' {
            $props = 'SamAccountName', 'Displayname', 'Title', 'Department', 'PasswordLastSet', 'LastLogonDate', 'Enabled', 'WhenCreated', 'WhenChanged'
            Get-ADUser -Identity $identity -Property $props | Select-Object -Property $props
            break
        }
        'computer' {
            $props = 'DnsHostName', 'OperatingSystem', 'IPv4Address', 'Location', 'Enabled', 'WhenCreated', 'WhenChanged'
            Get-ADComputer -Identity $identity -Property $props | Select-Object -Property $props
            break
        }
        default {
            Write-Warning "Unsupported object class '$($adObject.objectclass)' for identity '$Identity'."
        }
    }
}

function _formatdn {
    #format a distinguished name to look nicer
    [CmdletBinding()]
    Param([string]$DN)

    $parts = $dn -split "\,"
    $updates = [System.Collections.Generic.list[string]]::new()
    foreach ($part in $parts) {
        $split = $part -split "\="
        $name = [System.Globalization.CultureInfo]::CurrentCulture.TextInfo.ToTitleCase($split[1].trim().toLower())
        $transform = "{0}={1}" -f $split[0].trim().toUpper(), $name
        $updates.Add($transform)
    }
    $updates -join ","
}

#a private helper function to convert the objects to html fragments
Function _convertObjects {
    Param([object[]]$Objects)
    #convert each table to an XML fragment so I can insert a class attribute
    [xml]$frag = $objects | Sort-Object -property WhenChanged |
    Select-Object -Property DistinguishedName,Name,WhenCreated,WhenChanged,IsDeleted |
    ConvertTo-Html -Fragment

    for ($i = 1; $i -lt $frag.table.tr.count;$i++) {
        if (($frag.table.tr[$i].td[2] -as [datetime]) -ge $since) {
            #highlight new objects in green
            $class = $frag.CreateAttribute("class")
            $class.value="new"
            [void]$frag.table.tr[$i].Attributes.append($class)
        } #if new

        #insert the alert attribute if the object has been deleted.
        if ($frag.table.tr[$i].td[-1] -eq 'True') {
            #highlight deleted objects in red
            $class = $frag.CreateAttribute("class")
            $class.value="alert"
            [void]$frag.table.tr[$i].Attributes.append($class)
        } #if deleted
    } #for

    #write the innerXML (ie HTML code) as the function output
    $frag.InnerXml
}

function _getDNSName {
    [cmdletbinding()]
    Param([string]$Name)

    Try {
        $r = Resolve-DnsName -Name $Name -type A -ErrorAction Stop | Select-Object -first 1
        if ($r.name) {
            $r.name
        }
        else {
            #this should only happen if Resolve-DNSName compeletes without error but no result.
            $name
        }
    }
    Catch {
        write-warning $_.exception.message
        $name
    }
}
function _ToTitleCase {
    [cmdletbinding()]
    Param(
        [string]$Text
    )

    [System.Globalization.CultureInfo]::CurrentCulture.TextInfo.ToTitleCase($text)

}
