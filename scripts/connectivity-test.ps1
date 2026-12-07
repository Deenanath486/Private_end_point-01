<#
.SYNOPSIS
    Tests HTTPS and TCP connectivity to an Azure Storage Account via Private Endpoint.

.DESCRIPTION
    Verifies that the Windows VM can reach the Storage Account Blob endpoint
    over the private network path. Run this script from INSIDE the VM after
    confirming DNS resolution with dns-test.ps1.

.PARAMETER StorageAccountName
    The name of the Azure Storage Account (e.g. stdeenape001).

.PARAMETER ContainerName
    The Blob container name to test. Default: container1.

.PARAMETER ExpectedPrivateIp
    Optional. The expected Private Endpoint IP. If provided, the resolved IP
    is compared against this value for an exact-match test.

.EXAMPLE
    .\connectivity-test.ps1 -StorageAccountName "stdeenape001"

.EXAMPLE
    .\connectivity-test.ps1 -StorageAccountName "stdeenape001" -ContainerName "container1" -ExpectedPrivateIp "10.10.2.4"
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[a-z0-9]{3,24}$')]
    [string]$StorageAccountName,

    [Parameter(Mandatory = $false)]
    [string]$ContainerName = "container1",

    [Parameter(Mandatory = $false)]
    [string]$ExpectedPrivateIp = ""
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

function Write-Warn {
    param([string]$Message)
    Write-Host "[WARN] $Message" -ForegroundColor Yellow
}

function Write-Section {
    param([string]$Title)
    Write-Host ""
    Write-Host ("=" * 60) -ForegroundColor DarkGray
    Write-Host "  $Title" -ForegroundColor White
    Write-Host ("=" * 60) -ForegroundColor DarkGray
}

# ---------------------------------------------------------------------------
# Variables
# ---------------------------------------------------------------------------
$BlobFqdn       = "${StorageAccountName}.blob.core.windows.net"
$BlobServiceUrl = "https://${BlobFqdn}"
$ContainerUrl   = "https://${BlobFqdn}/${ContainerName}?restype=container"
$BlobPort       = 443
$passCount      = 0
$failCount      = 0

Write-Section "Azure Private Endpoint — Connectivity Test"
Write-Info "Storage Account : $StorageAccountName"
Write-Info "Blob FQDN       : $BlobFqdn"
Write-Info "Container URL   : $ContainerUrl"
Write-Info "Timestamp       : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"

# ---------------------------------------------------------------------------
# Test 1: TCP port 443 reachability — Test-NetConnection
# ---------------------------------------------------------------------------
Write-Section "Test 1: TCP Port 443 Reachability (Test-NetConnection)"
try {
    Write-Info "Testing TCP connection to ${BlobFqdn}:${BlobPort} ..."
    $tcnResult = Test-NetConnection -ComputerName $BlobFqdn -Port $BlobPort -InformationLevel Detailed -WarningAction SilentlyContinue

    Write-Info "Remote address  : $($tcnResult.RemoteAddress)"
    Write-Info "TCP test result : $($tcnResult.TcpTestSucceeded)"
    Write-Info "Ping succeeded  : $($tcnResult.PingSucceeded)"

    if ($tcnResult.TcpTestSucceeded) {
        Write-Pass "TCP port 443 reachable at $($tcnResult.RemoteAddress)"
        $passCount++

        # Verify the remote address is not a public IP
        $remoteIp = $tcnResult.RemoteAddress.ToString()
        if ($remoteIp -match '^(20\.|52\.|13\.|40\.|104\.)') {
            Write-Warn "Connected to a PUBLIC IP ($remoteIp) — traffic may not be using the Private Endpoint path!"
            Write-Warn "Check DNS resolution with dns-test.ps1 first."
        }
        else {
            Write-Pass "Remote IP $remoteIp appears to be private — using Private Endpoint path."
            $passCount++
        }

        # Exact IP match if expected IP was provided
        if ($ExpectedPrivateIp -ne "" -and $remoteIp -eq $ExpectedPrivateIp) {
            Write-Pass "Remote IP exactly matches expected Private Endpoint IP: $ExpectedPrivateIp"
            $passCount++
        }
        elseif ($ExpectedPrivateIp -ne "") {
            Write-Warn "Remote IP $remoteIp does not match expected $ExpectedPrivateIp — verify PE IP in Azure portal."
        }
    }
    else {
        Write-Fail "TCP port 443 UNREACHABLE at $BlobFqdn — check NSG, firewall, and PE status."
        $failCount++
    }
}
catch {
    Write-Fail "Test-NetConnection failed: $_"
    $failCount++
}

# ---------------------------------------------------------------------------
# Test 2: HTTPS connectivity to Blob service root
# ---------------------------------------------------------------------------
Write-Section "Test 2: HTTPS Connectivity to Blob Service Endpoint"
try {
    Write-Info "Sending HTTPS request to $BlobServiceUrl ..."

    # StorageErrorDocument returned (e.g. 400 UnsupportedHttpVerb) is actually
    # a success — it means we reached the Storage service over HTTPS.
    $response = Invoke-WebRequest -Uri $BlobServiceUrl `
                                  -Method GET `
                                  -UseBasicParsing `
                                  -TimeoutSec 15 `
                                  -ErrorAction SilentlyContinue

    $statusCode = $response.StatusCode
    Write-Info "HTTP status code: $statusCode"

    # 200 or any 4xx from Storage = we reached the endpoint
    if ($statusCode -in @(200, 400, 401, 403, 404, 409)) {
        Write-Pass "HTTPS connection to Blob service succeeded (HTTP $statusCode — Storage endpoint reachable)."
        $passCount++
    }
    else {
        Write-Warn "Unexpected HTTP status: $statusCode — verify manually."
    }
}
catch [System.Net.WebException] {
    $statusCode = [int]$_.Exception.Response.StatusCode
    Write-Info "HTTP status code: $statusCode (from WebException)"

    # 4xx from Storage service = we reached it; auth/permissions issue expected
    if ($statusCode -in @(400, 401, 403, 404, 409)) {
        Write-Pass "HTTPS connection to Blob service succeeded (HTTP $statusCode — Storage endpoint reachable over private path)."
        $passCount++
    }
    else {
        Write-Fail "HTTPS request failed with unexpected status $statusCode : $_"
        $failCount++
    }
}
catch {
    Write-Fail "HTTPS connectivity test failed: $_"
    Write-Info "If the error is a connection timeout, the Private Endpoint may not be reachable."
    Write-Info "If the error mentions SSL, the certificate is still valid (Storage uses wildcard *.blob.core.windows.net)."
    $failCount++
}

# ---------------------------------------------------------------------------
# Test 3: curl.exe — Blob container URL
# ---------------------------------------------------------------------------
Write-Section "Test 3: curl.exe — Blob Container URL"
$curlPath = "C:\Windows\System32\curl.exe"
if (Test-Path $curlPath) {
    try {
        Write-Info "Testing $ContainerUrl with curl.exe ..."
        $curlOutput = & $curlPath --silent --show-error --max-time 15 `
                                  --write-out "%{http_code}" `
                                  --output NUL `
                                  $ContainerUrl 2>&1

        # curl.exe returns HTTP code as last token
        $httpCode = $curlOutput | Select-Object -Last 1
        Write-Info "curl.exe HTTP code: $httpCode"

        # 400/401/403/404/409 all mean we reached the Storage service
        if ($httpCode -in @("200", "400", "401", "403", "404", "409")) {
            Write-Pass "curl.exe reached Blob container endpoint (HTTP $httpCode)."
            $passCount++
        }
        elseif ($httpCode -eq "000") {
            Write-Fail "curl.exe returned HTTP 000 — connection refused or timeout. PE may be unreachable."
            $failCount++
        }
        else {
            Write-Warn "curl.exe returned HTTP $httpCode — verify manually."
        }
    }
    catch {
        Write-Fail "curl.exe test failed: $_"
        $failCount++
    }
}
else {
    Write-Warn "curl.exe not found at $curlPath — skipping curl test."
    Write-Info "curl.exe is built into Windows 10/Server 2019+ at C:\Windows\System32\curl.exe"
}

# ---------------------------------------------------------------------------
# Test 4: Blob URL connectivity using .NET HttpClient
# ---------------------------------------------------------------------------
Write-Section "Test 4: .NET HttpClient — Blob Service URL"
try {
    Write-Info "Testing with .NET HttpClient (no proxy) ..."

    $handler = [System.Net.Http.HttpClientHandler]::new()
    $handler.UseProxy = $false
    $client  = [System.Net.Http.HttpClient]::new($handler)
    $client.Timeout = [System.TimeSpan]::FromSeconds(15)

    $requestTask = $client.GetAsync($BlobServiceUrl)
    $null = $requestTask.Wait(20000) # wait up to 20s

    if ($requestTask.IsCompleted -and -not $requestTask.IsFaulted) {
        $statusCode = [int]$requestTask.Result.StatusCode
        Write-Info ".NET HttpClient status: $statusCode"

        if ($statusCode -in @(200, 400, 401, 403, 404, 409)) {
            Write-Pass ".NET HttpClient reached Blob endpoint (HTTP $statusCode)."
            $passCount++
        }
        else {
            Write-Warn ".NET HttpClient returned $statusCode — check manually."
        }
    }
    else {
        Write-Fail ".NET HttpClient request did not complete or faulted."
        if ($requestTask.Exception) {
            Write-Info "Exception: $($requestTask.Exception.InnerException.Message)"
        }
        $failCount++
    }

    $client.Dispose()
    $handler.Dispose()
}
catch {
    Write-Fail ".NET HttpClient test failed: $_"
    $failCount++
}

# ---------------------------------------------------------------------------
# Test 5: Private Endpoint IP verification via DNS cross-check
# ---------------------------------------------------------------------------
Write-Section "Test 5: Private Endpoint IP Cross-Check"
try {
    $dnsResolved = [System.Net.Dns]::GetHostAddresses($BlobFqdn) |
                   Where-Object { $_.AddressFamily -eq 'InterNetwork' } |
                   Select-Object -ExpandProperty IPAddressToString |
                   Select-Object -First 1

    Write-Info "DNS resolved IP: $dnsResolved"

    if ($dnsResolved -match '^10\.') {
        Write-Pass "Resolved IP $dnsResolved is in RFC 1918 private space (10.x.x.x) — using Private Endpoint."
        $passCount++
    }
    elseif ($dnsResolved -match '^172\.(1[6-9]|2[0-9]|3[01])\.') {
        Write-Pass "Resolved IP $dnsResolved is in RFC 1918 private space (172.16-31.x.x) — using Private Endpoint."
        $passCount++
    }
    elseif ($dnsResolved -match '^192\.168\.') {
        Write-Pass "Resolved IP $dnsResolved is in RFC 1918 private space (192.168.x.x) — using Private Endpoint."
        $passCount++
    }
    else {
        Write-Fail "Resolved IP $dnsResolved is NOT a private IP — DNS is returning public address!"
        $failCount++
    }
}
catch {
    Write-Fail "IP cross-check failed: $_"
    $failCount++
}

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
Write-Section "Connectivity Test Summary"
$total = $passCount + $failCount
Write-Host "  Total Tests : $total" -ForegroundColor White
Write-Host "  Passed      : $passCount" -ForegroundColor Green
Write-Host "  Failed      : $failCount" -ForegroundColor $(if ($failCount -gt 0) { 'Red' } else { 'Green' })
Write-Host ""

if ($failCount -eq 0) {
    Write-Host "  RESULT: ALL CONNECTIVITY TESTS PASSED" -ForegroundColor Green
    Write-Host "  The VM is communicating with Azure Blob Storage via Private Endpoint." -ForegroundColor Green
    Write-Host ""
    Write-Host "  Next step: Disable public network access on the Storage Account:" -ForegroundColor Cyan
    Write-Host "    Set storage_public_network_access_enabled = false in terraform.tfvars" -ForegroundColor Cyan
    Write-Host "    Then run: terraform apply" -ForegroundColor Cyan
}
else {
    Write-Host "  RESULT: $failCount TEST(S) FAILED" -ForegroundColor Red
    Write-Host ""
    Write-Host "  Troubleshooting checklist:" -ForegroundColor Yellow
    Write-Host "    1. Run dns-test.ps1 first — connectivity depends on correct DNS." -ForegroundColor Yellow
    Write-Host "    2. Verify PE provisioning state is 'Succeeded' in Azure portal." -ForegroundColor Yellow
    Write-Host "    3. Check Storage Account firewall — must allow VM subnet or public." -ForegroundColor Yellow
    Write-Host "    4. Verify NSG on PE subnet does not block outbound 443." -ForegroundColor Yellow
    Write-Host "    5. Run: ipconfig /flushdns" -ForegroundColor Yellow
    Write-Host "    6. Restart this PowerShell session and re-run the test." -ForegroundColor Yellow
}
Write-Host ""
