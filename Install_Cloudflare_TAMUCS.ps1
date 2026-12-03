
# ============================================================
# Cloudflare One Client - Evergreen Installer
# Texas A&M University - Technology Services
#
# Designed for: ManageEngine Endpoint Central / SSP
# Execution Context: SYSTEM or elevated Administrator
# ============================================================

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

# ------------------------------------------------------------
# Configuration
# ------------------------------------------------------------

$DownloadURL = "https://downloads.cloudflareclient.com/v1/download/windows/ga"

$Organization = "tamucs"
$ServiceMode  = "warp"
$Onboarding   = "false"
$SupportURL   = "https://u.tamu.edu/cloudflare"

$LogFolder = "C:\ProgramData\TAMU\Logs\Cloudflare"
$WorkFolder = Join-Path $LogFolder ([guid]::NewGuid().ToString())

$Installer = Join-Path $WorkFolder "Cloudflare_WARP.msi"
$LogFile = Join-Path $LogFolder ("WARP_Install_{0}.log" -f (Get-Date -Format "yyyyMMdd_HHmmss"))

$ExitCode = 1

try {

    # --------------------------------------------------------
    # Verify administrative privileges
    # --------------------------------------------------------

    $Identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $Principal = New-Object Security.Principal.WindowsPrincipal($Identity)

    if (-not $Principal.IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator
    )) {
        throw "Administrative privileges are required."
    }

    # --------------------------------------------------------
    # Prepare working directories
    # --------------------------------------------------------

    New-Item -Path $LogFolder -ItemType Directory -Force | Out-Null
    New-Item -Path $WorkFolder -ItemType Directory -Force | Out-Null

    # Enable TLS 1.2 for Windows PowerShell 5.1
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

    # --------------------------------------------------------
    # Download latest stable Cloudflare MSI
    # --------------------------------------------------------

    Write-Output "Downloading latest stable Cloudflare One Client..."

    Invoke-WebRequest `
        -Uri $DownloadURL `
        -OutFile $Installer `
        -UseBasicParsing `
        -TimeoutSec 300

    if (-not (Test-Path $Installer)) {
        throw "Installer download failed."
    }

    Write-Output "Download completed."

    # --------------------------------------------------------
    # Verify digital signature and publisher
    # --------------------------------------------------------

    Write-Output "Verifying installer digital signature..."

    $Signature = Get-AuthenticodeSignature -FilePath $Installer

    if ($Signature.Status -ne "Valid") {
        throw "Invalid installer signature: $($Signature.Status)"
    }

    if ($Signature.SignerCertificate.Subject -notmatch '(?i)(^|,\s*)O="?Cloudflare, Inc\."?(,|$)') {
        throw "Unexpected installer publisher."
    }

    Write-Output "Digital signature verified."
    Write-Output "Publisher: $($Signature.SignerCertificate.Subject)"

    $Hash = Get-FileHash -Path $Installer -Algorithm SHA256
    Write-Output "SHA256: $($Hash.Hash)"

    # --------------------------------------------------------
    # Install Cloudflare One Client
    # --------------------------------------------------------

    $Arguments = @(
        "/i"
        "`"$Installer`""
        "/qn"
        "/norestart"
        "/L*v"
        "`"$LogFile`""
        "ORGANIZATION=`"$Organization`""
        "SERVICE_MODE=`"$ServiceMode`""
        "ONBOARDING=`"$Onboarding`""
        "SUPPORT_URL=`"$SupportURL`""
    )

    Write-Output "Installing Cloudflare One Client..."
    Write-Output "Organization: $Organization"

    $Process = Start-Process `
        -FilePath "$env:SystemRoot\System32\msiexec.exe" `
        -ArgumentList $Arguments `
        -Wait `
        -PassThru `
        -NoNewWindow

    # --------------------------------------------------------
    # Evaluate Windows Installer exit code
    # --------------------------------------------------------

    $ExitCode = $Process.ExitCode

    switch ($ExitCode) {

        0 {
            Write-Output "SUCCESS: Installation completed."
        }

        3010 {
            Write-Output "SUCCESS: Installation completed. Restart required."
        }

        1641 {
            Write-Output "SUCCESS: Windows Installer initiated a restart."
        }

        1618 {
            Write-Output "ERROR: Another installation is in progress."
        }

        1638 {
            Write-Output "ERROR: Another version is already installed."
        }

        default {
            Write-Output "ERROR: Installation failed with code $ExitCode."
        }
    }

    Write-Output "MSI log: $LogFile"

}
catch {

    Write-Output "ERROR: $($_.Exception.Message)"
    $ExitCode = 1

}
finally {

    # Remove temporary installer; retain installation logs
    if (Test-Path $WorkFolder) {
        Remove-Item -Path $WorkFolder -Recurse -Force -ErrorAction SilentlyContinue
    }

}

exit $ExitCode
