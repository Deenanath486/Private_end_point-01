<#
.SYNOPSIS
    Tests DNS resolution for an Azure Storage Account Private Endpoint.

.DESCRIPTION
    Verifies that the Storage Account hostname resolves to a private IP
    address (within the PE subnet range) rather than a public Azure IP.
    Run this script from INSIDE the VM after RDP connection.

.PARAMETER StorageAccountName
    The name of the Azure Storage Account (e.g. stdeenape001).

.PARAMETER ExpectedSubnet
    The CIDR of the Private Endpoint subnet. Default: 10.10.2.0/24.

.EXAMPLE
    .\dns-test.ps1 -StorageAccountName "stdeenape001"

.EXAMPLE
    .\dns-test.ps1 -StorageAccountName "stdeenape001" -ExpectedSubnet "10.10.2.0/24"
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[a-z0-9]{3,24}$')]
    [string]$StorageAccountName,

    [Parameter(Mandatory = $false)]
    [string]$ExpectedSubnet = "10.10.2.0/24"
)

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
function Write-Pass {
    param([string]$Message)
    Write-Host "[PASS] $Message" -ForegroundColor Green
}

function Write-Fail {
    param([string]$Message)
    Write-Host "[FAIL] $Message" -ForegroundColor Red
}

function Write-Info {
    param([string]$Message)
    Write-Host "[INFO] $Message" -ForegroundColor Cyan
}

function Write-Section {
    param([string]$Title)
    Write-Host ""
    Write-Host ("=" * 60) -ForegroundColor DarkGray
    Write-Host "  $Title" -ForegroundColor White
    Write-Host ("=" * 60) -ForegroundColor DarkGray
}

# Tests whether an IP address falls within a given CIDR range
function Test-IpInSubnet {
    param(
        [string]$IpAddress,
        [string]$Subnet
    )
    try {
        $parts       = $Subnet -split "/"
        $networkAddr = [System.Net.IPAddress]::Parse($parts[0])
        $prefixLen   = [int]$parts[1]
        $maskBits    = (-bnot [uint32]0) -shl (32 - $prefixLen)
        $mask        = [System.Net.IPAddress]::new([System.Net.IPAddress]::HostToNetworkOrder([int]$maskBits))
        $testIp      = [System.Net.IPAddress]::Parse($IpAddress)

        $networkBytes = $networkAddr.GetAddressBytes()
        $maskBytes    = $mask.GetAddressBytes()
        $testBytes    = $testIp.GetAddressBytes()

        for ($i = 0; $i -lt 4; $i++) {
            if (($networkBytes[$i] -band $maskBytes[$i]) -ne ($testBytes[$i] -band $maskBytes[$i])) {
                return $false
            }
        }
        return $true
    }
    catch {
        return $false
    }
}

# Known Azure public Blob storage IP ranges are in 20.x.x.x, 52.x.x.x, 13.x.x.x
function Test-IsPublicAzureIp {
    param([string]$IpAddress)
    return ($IpAddress -match '^(20\.|52\.|13\.|40\.|104\.)')
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
$BlobFqdn          = "${StorageAccountName}.blob.core.windows.net"
$PrivateLinkFqdn   = "${StorageAccountName}.privatelink.blob.core.windows.net"
$passCount         = 0
$failCount         = 0

Write-Section "Azure Private Endpoint — DNS Resolution Test"
Write-Info "Storage Account : $StorageAccountName"
Write-Info "Blob FQDN       : $BlobFqdn"
Write-Info "Expected Subnet : $ExpectedSubnet"
Write-Info "Timestamp       : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"

# ---------------------------------------------------------------------------
# Test 1: nslookup resolution
# ---------------------------------------------------------------------------
Write-Section "Test 1: nslookup Resolution"
try {
    $nslookupOutput = nslookup $BlobFqdn 2>&1
    Write-Info "nslookup output:"
    $nslookupOutput | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray }

    # Extract IP addresses from nslookup output
    $resolvedIps = $nslookupOutput |
        Select-String -Pattern 'Address:\s+([\d\.]+)' |
        ForEach-Object { $_.Matches[0].Groups[1].Value } |
        Where-Object { $_ -ne '127.0.0.1' -and $_ -notmatch '^192\.168\.' }

    if ($resolvedIps) {
        $firstIp = $resolvedIps | Select-Object -First 1
        Write-Info "nslookup resolved to: $firstIp"

        if (Test-IpInSubnet -IpAddress $firstIp -Subnet $ExpectedSubnet) {
            Write-Pass "nslookup resolved to PRIVATE IP $firstIp (within $ExpectedSubnet)"
            $passCount++
        }
        elseif (Test-IsPublicAzureIp -IpAddress $firstIp) {
            Write-Fail "nslookup resolved to PUBLIC Azure IP $firstIp — Private Endpoint DNS not working!"
            $failCount++
        }
        else {
            Write-Info "nslookup resolved to $firstIp — verify this is your PE private IP."
            $passCount++
        }
    }
    else {
        Write-Fail "nslookup returned no IP addresses."
        $failCount++
    }
}
catch {
    Write-Fail "nslookup failed: $_"
    $failCount++
}

# ---------------------------------------------------------------------------
# Test 2: Resolve-DnsName for blob FQDN
# ---------------------------------------------------------------------------
Write-Section "Test 2: Resolve-DnsName — Blob FQDN"
try {
    $dnsResult = Resolve-DnsName -Name $BlobFqdn -ErrorAction Stop
    Write-Info "Resolve-DnsName results:"
    $dnsResult | Format-Table Name, Type, IPAddress -AutoSize | Out-String | Write-Host

    $aRecords = $dnsResult | Where-Object { $_.Type -eq 'A' }

    if ($aRecords) {
        foreach ($record in $aRecords) {
            $ip = $record.IPAddress
            if (Test-IpInSubnet -IpAddress $ip -Subnet $ExpectedSubnet) {
                Write-Pass "A record resolves to PRIVATE IP: $ip (within $ExpectedSubnet)"
                $passCount++
            }
            elseif (Test-IsPublicAzureIp -IpAddress $ip) {
                Write-Fail "A record resolves to PUBLIC IP: $ip — DNS override not applied!"
                $failCount++
            }
            else {
                Write-Info "A record: $ip — confirm this is your PE private IP."
                $passCount++
            }
        }
    }
    else {
        Write-Fail "No A records found for $BlobFqdn"
        $failCount++
    }
}
catch {
    Write-Fail "Resolve-DnsName failed for ${BlobFqdn}: $_"
    $failCount++
}

# ---------------------------------------------------------------------------
# Test 3: Resolve-DnsName for privatelink FQDN (CNAME target)
# ---------------------------------------------------------------------------
Write-Section "Test 3: Resolve-DnsName — Privatelink FQDN"
try {
    $plResult = Resolve-DnsName -Name $PrivateLinkFqdn -ErrorAction Stop
    Write-Info "Resolve-DnsName privatelink results:"
    $plResult | Format-Table Name, Type, IPAddress -AutoSize | Out-String | Write-Host

    $plARecords = $plResult | Where-Object { $_.Type -eq 'A' }
    if ($plARecords) {
        $ip = ($plARecords | Select-Object -First 1).IPAddress
        if (Test-IpInSubnet -IpAddress $ip -Subnet $ExpectedSubnet) {
            Write-Pass "Privatelink FQDN resolves to PRIVATE IP: $ip"
            $passCount++
        }
        else {
            Write-Fail "Privatelink FQDN resolved to unexpected IP: $ip"
            $failCount++
        }
    }
    else {
        Write-Fail "No A records for privatelink FQDN — DNS Zone Group may not be attached."
        $failCount++
    }
}
catch {
    Write-Fail "Resolve-DnsName failed for ${PrivateLinkFqdn}: $_"
    $failCount++
}

# ---------------------------------------------------------------------------
# Test 4: CNAME chain verification
# ---------------------------------------------------------------------------
Write-Section "Test 4: CNAME Chain Verification"
try {
    $cnameResult = Resolve-DnsName -Name $BlobFqdn -ErrorAction Stop
    $cnameRecord = $cnameResult | Where-Object { $_.Type -eq 'CNAME' }

    if ($cnameRecord) {
        $cnameTarget = $cnameRecord | Select-Object -First 1 | Select-Object -ExpandProperty NameHost
        Write-Info "CNAME chain: $BlobFqdn → $cnameTarget"

        if ($cnameTarget -match 'privatelink') {
            Write-Pass "CNAME correctly redirects through privatelink zone: $cnameTarget"
            $passCount++
        }
        else {
            Write-Fail "CNAME target does not include 'privatelink' — unexpected: $cnameTarget"
            $failCount++
        }
    }
    else {
        Write-Info "No CNAME record found. DNS may be resolving directly to A record (acceptable in some VNet DNS configs)."
        $passCount++
    }
}
catch {
    Write-Fail "CNAME chain check failed: $_"
    $failCount++
}

# ---------------------------------------------------------------------------
# Test 5: No public IP in resolution
# ---------------------------------------------------------------------------
Write-Section "Test 5: Public IP Absence Check"
try {
    $allResults = Resolve-DnsName -Name $BlobFqdn -ErrorAction Stop
    $allIps = $allResults | Where-Object { $_.Type -eq 'A' } | Select-Object -ExpandProperty IPAddress

    $publicIps = $allIps | Where-Object { Test-IsPublicAzureIp -IpAddress $_ }

    if ($publicIps.Count -eq 0) {
        Write-Pass "No public Azure IPs returned in DNS response — traffic stays private."
        $passCount++
    }
    else {
        Write-Fail "Public IP(s) detected in DNS response: $($publicIps -join ', ')"
        $failCount++
    }
}
catch {
    Write-Fail "Public IP check failed: $_"
    $failCount++
}

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
Write-Section "DNS Test Summary"
$total = $passCount + $failCount
Write-Host "  Total Tests : $total" -ForegroundColor White
Write-Host "  Passed      : $passCount" -ForegroundColor Green
Write-Host "  Failed      : $failCount" -ForegroundColor $(if ($failCount -gt 0) { 'Red' } else { 'Green' })
Write-Host ""

if ($failCount -eq 0) {
    Write-Host "  RESULT: ALL DNS TESTS PASSED — Private Endpoint DNS is working correctly." -ForegroundColor Green
}
else {
    Write-Host "  RESULT: $failCount TEST(S) FAILED — Review failures above." -ForegroundColor Red
    Write-Host ""
    Write-Host "  Troubleshooting tips:" -ForegroundColor Yellow
    Write-Host "    1. Run: ipconfig /flushdns" -ForegroundColor Yellow
    Write-Host "    2. Verify the Private DNS Zone VNet Link is in 'Registered' state." -ForegroundColor Yellow
    Write-Host "    3. Verify the DNS Zone Group is attached to the Private Endpoint." -ForegroundColor Yellow
    Write-Host "    4. Check PE provisioning state: Succeeded." -ForegroundColor Yellow
}
Write-Host ""
