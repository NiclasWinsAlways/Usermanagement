# UserManagement.ps1 - Advanced version for Øvelse 2

# Global liste til brugere
$global:Users = @()   # hver bruger er et objekt med Name og Age

#---------------------------------------------------------
# New-User - opret ny bruger (Add-User advanced)
#---------------------------------------------------------
function New-User {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(Mandatory, Position = 1)]
        [ValidateRange(1, 120)]
        [int]$Age
    )

    # Tjek om brugeren allerede findes
    if ($global:Users.Name -contains $Name) {
        Write-Error "Bruger '$Name' findes allerede."
        return
    }

    $user = [PSCustomObject]@{
        Name = $Name
        Age  = $Age
    }

    Write-Verbose "Opretter bruger '$Name' med alder $Age."

    # Sørg for at Users altid er et array
    $global:Users = @($global:Users) + $user

    # Output det oprettede objekt
    return $user
}

#---------------------------------------------------------
# Get-User - hent én/flere brugere, støtte pipeline & wildcard
#---------------------------------------------------------
function Get-User {
    [CmdletBinding()]
    param(
        [Parameter(ValueFromPipeline, ValueFromPipelineByPropertyName, Position = 0)]
        [string[]]$Name
    )

    begin {
        $results = @()
    }

    process {
        # Hvis der ikke er angivet Name → returnér alle brugere
        if (-not $PSBoundParameters.ContainsKey('Name') -or -not $Name) {
            $results += $global:Users
            return
        }

        foreach ($n in $Name) {
            # Understøt wildcard, fx "P*"
            $match = $global:Users | Where-Object { $_.Name -like $n }
            $results += $match
        }
    }

    end {
        $results
    }
}

#---------------------------------------------------------
# Set-User - opdater bruger (Update-User advanced)
# Input kan komme fra pipeline (objekter) eller via navn
#---------------------------------------------------------
function Set-User {
    [CmdletBinding()]
    param(
        # Navn kan komme fra pipeline-objektet (Name property)
        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Name,

        [Parameter(Mandatory)]
        [ValidateRange(1, 120)]
        [int]$Age
    )

    process {
        if (-not $Name) {
            Write-Error "Name er påkrævet for at opdatere en bruger."
            return
        }

        $user = $global:Users | Where-Object { $_.Name -eq $Name } | Select-Object -First 1

        if (-not $user) {
            Write-Error "Bruger '$Name' blev ikke fundet."
            return
        }

        $oldAge = $user.Age

        if ($oldAge -ne $Age) {
            Write-Verbose "Ændrer alder for '$Name' fra $oldAge til $Age."
            $user.Age = $Age
        }
        else {
            Write-Verbose "Alder for '$Name' er allerede $Age - ingen ændring."
        }

        $user
    }
}

#---------------------------------------------------------
# Remove-User - slet bruger(e)
# Understøtter Confirm/WhatIf via SupportsShouldProcess
#---------------------------------------------------------
function Remove-User {
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    param(
        [Parameter(ValueFromPipeline, ValueFromPipelineByPropertyName, Position = 0)]
        [string[]]$Name
    )

    process {
        if (-not $Name) { return }

        foreach ($n in $Name) {
            if ($PSCmdlet.ShouldProcess($n, "Remove user")) {
                # Tving resultat til array
                $global:Users = @($global:Users | Where-Object { $_.Name -ne $n })
                Write-Verbose "Bruger '$n' er blevet fjernet."
            }
        }
    }
}

#---------------------------------------------------------
# Export-Users - eksporter alle brugere til JSON-fil
#---------------------------------------------------------
function Export-Users {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    process {
        $dir = Split-Path -Path $Path -Parent
        if ($dir -and -not (Test-Path $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }

        if (-not (Test-Path $Path)) {
            New-Item -ItemType File -Path $Path -Force | Out-Null
        }

        $json = $global:Users | ConvertTo-Json -Depth 5
        $json | Set-Content -Path $Path

        Write-Verbose "Eksporterede $($global:Users.Count) brugere til '$Path'."
    }
}

#---------------------------------------------------------
# Import-Users - importér brugere fra JSON-fil
# Merge med eksisterende uden at overskrive
#---------------------------------------------------------
function Import-Users {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    process {
        if (-not (Test-Path $Path)) {
            Write-Error "Filen '$Path' blev ikke fundet."
            return
        }

        $json = Get-Content -Path $Path -Raw

        if (-not $json) {
            Write-Verbose "Filen '$Path' er tom - ingen brugere at importere."
            return
        }

        try {
            $imported = $json | ConvertFrom-Json
        }
        catch {
            Write-Error "Filen '$Path' indeholder ikke gyldig JSON: $_"
            return
        }

        if ($null -eq $imported) {
            Write-Verbose "Ingen brugere i JSON-data."
            return
        }

        if ($imported -isnot [System.Collections.IEnumerable]) {
            $imported = @($imported)
        }

        foreach ($user in $imported) {
            if ($global:Users.Name -contains $user.Name) {
                Write-Verbose "Springer eksisterende bruger '$($user.Name)' over."
            }
            else {
                Write-Verbose "Importerer bruger '$($user.Name)'."
                $global:Users = @($global:Users) + [PSCustomObject]@{
                    Name = $user.Name
                    Age  = $user.Age
                }
            }
        }
    }
}

Write-Host "Advanced UserManagement script loaded. Functions: New-User, Get-User, Set-User, Remove-User, Export-Users, Import-Users"
