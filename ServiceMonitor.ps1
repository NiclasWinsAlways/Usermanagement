<#
.SYNOPSIS
  Øvelse 3 - PowerShell: Overvåg kørende services og tilknyttede processer.

.BESKRIVELSE
  - Finder alle kørende (Running) Windows-services
  - Knytter hver service til dens proces via WMI (Win32_Service)
  - Henter CPU- og hukommelsesforbrug for processen
  - Sorterer efter CPU-forbrug (højeste først)
  - Viser resultatet i en tabel
  - Gemmer resultatet i en logfil med tidsstempel i filnavnet
  - Understøtter -Top parameter (hvor mange rækker der vises)
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [int]$Top = 10   # Standard: vis top 10, kan ændres via -Top
)

Write-Verbose "Henter kørende services..."

# 1. Hent alle kørende services
$services = Get-Service | Where-Object { $_.Status -eq 'Running' }

# Forbered liste til resultater
$results = @()

foreach ($svc in $services) {
    # 2. Brug WMI til at knytte service til proces (ProcessId)
    $wmi = Get-WmiObject -Class Win32_Service -Filter "Name='$($svc.Name)'" -ErrorAction SilentlyContinue

    if (-not $wmi) {
        continue
    }

    # Brug ikke $PID (read-only) — brug en lokal variabel
    $processId = $wmi.ProcessId

    # Nogle services har ingen tilknyttet proces (processId = 0)
    if (-not $processId -or $processId -eq 0) {
        continue
    }

    # 3. Hent proces-info (CPU og hukommelse)
    $proc = Get-Process -Id $processId -ErrorAction SilentlyContinue
    if (-not $proc) {
        continue
    }

    # CPU = samlet CPU-tid i sekunder
    # WorkingSet64 = hukommelsesforbrug i bytes → konvertér til MB
    $cpu   = $proc.CPU
    $memMB = [math]::Round($proc.WorkingSet64 / 1MB, 2)

    # 3. Byg et objekt med de ønskede felter
    $obj = [PSCustomObject]@{
        ServiceName = $svc.Name
        DisplayName = $svc.DisplayName
        ProcessId   = $processId
        CPU         = $cpu
        MemoryMB    = $memMB
    }

    $results += $obj
}

# 4. Sorter efter mest ressourcekrævende (CPU, derefter hukommelse)
$sorted =
    $results |
    Sort-Object -Property CPU, MemoryMB -Descending

# 6. Understøt parameter -Top (brugeren bestemmer hvor mange der vises)
if ($Top -gt 0) {
    $sorted = $sorted | Select-Object -First $Top
}

# 10. Vis i en pæn tabel i konsollen
$sorted | Format-Table -AutoSize

# 5. Gem resultat i logfil med tidsstempel
$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$logFile   = Join-Path -Path $PSScriptRoot -ChildPath "ServiceLog_$timestamp.log"

$sorted |
    Select-Object ServiceName, DisplayName, ProcessId, CPU, MemoryMB |
    Out-File -FilePath $logFile -Encoding UTF8

Write-Host "Resultat gemt i logfil: $logFile"
