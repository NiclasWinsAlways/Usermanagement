# UserManagement.ps1
# Global liste til brugere
$global:Users = @()   # hver bruger bliver et objekt med Name og Age

function Add-User {
    param(
        [string]$Name,
        [int]$Age
    )

    $user = [PSCustomObject]@{
        Name = $Name
        Age  = $Age
    }

    $global:Users += $user
}

function Get-Users {
    param(
        [string]$Name
    )

    if ($Name) {
        # Find specifik bruger og returnér
        $global:Users | Where-Object { $_.Name -eq $Name }
    }
    else {
        # Hvis der ikke er navn, så vis alle
        $global:Users
    }
}

function Update-Users {
    param(
        [string]$Name,
        [int]$Age
    )

    $user = $global:Users | Where-Object { $_.Name -eq $Name }

    if ($user) {
        $user.Age = $Age
    }
    else {
        Write-Output "Bruger '$Name' blev ikke fundet."
    }
}

function Remove-User {
    param(
        [string]$Name
    )

    # Fjern brugeren fra listen
    $global:Users = $global:Users | Where-Object { $_.Name -ne $Name }
}
