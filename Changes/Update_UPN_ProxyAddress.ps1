# Exporta tu hoja como CSV codificado en UTF-8
$usuarios = Import-Csv -Path "C:\CSV\Change_Object_Sharkdumpv2.csv" -Encoding UTF8

foreach ($u in $usuarios) {
    $sam         = $u.SamAccountName.Trim()
    $newUpn      = $u.NewUPN.Trim()
    $primarySmtp = $u.PrimarySMTP.Trim() # Ej: SMTP:adribeac@sharkdump.org.pe

    if ([string]::IsNullOrWhiteSpace($sam)) { continue }

    # Establecer PrimarySMTP desde NewUPN si viene vacío
    if ([string]::IsNullOrWhiteSpace($primarySmtp) -and -not [string]::IsNullOrWhiteSpace($newUpn)) {
        $primarySmtp = "SMTP:" + $newUpn
        Write-Host "[$sam] PrimarySMTP establecido -> $primarySmtp" -ForegroundColor Magenta
    }

    # Construir lista de proxyAddresses (sin usar Mail)
    $proxies = @()
    if (-not [string]::IsNullOrWhiteSpace($primarySmtp)) {
        if ($primarySmtp -notmatch '^SMTP:') {
            $primarySmtp = "SMTP:" + $primarySmtp
        }
        $proxies += $primarySmtp
    }

    # Actualizar UserPrincipalName y proxyAddresses con la misma estructura base
    if (-not [string]::IsNullOrWhiteSpace($newUpn) -and $proxies.Count -gt 0) {
        Set-ADUser -Identity $sam -UserPrincipalName $newUpn -Replace @{ proxyAddresses = $proxies }
        Write-Host "[$sam] UPN -> $newUpn | proxyAddresses -> $($proxies -join ', ')" -ForegroundColor Green
    }
    elseif (-not [string]::IsNullOrWhiteSpace($newUpn)) {
        Set-ADUser -Identity $sam -UserPrincipalName $newUpn
        Write-Host "[$sam] UPN -> $newUpn (sin proxyAddresses para asignar)" -ForegroundColor Yellow
    }
    elseif ($proxies.Count -gt 0) {
        Set-ADUser -Identity $sam -Replace @{ proxyAddresses = $proxies }
        Write-Host "[$sam] proxyAddresses -> $($proxies -join ', ')" -ForegroundColor Cyan
    }
}
