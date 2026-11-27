$SearchBase = "OU=Usuarios,DC=daryza,DC=local"
$Server     = "DC-DARYZA.daryza.local"                 
$SoloHabilitados = $false              # $true = solo cuentas habilitadas
$OutFile    = "C:\Reporte_AD\Inventario_AD_Usuarios_$(Get-Date -Format 'yyyyMMdd_HHmm').csv"
# ================================

Import-Module ActiveDirectory -ErrorAction Stop
if (-not (Test-Path (Split-Path $OutFile))) { New-Item -ItemType Directory -Path (Split-Path $OutFile) -Force | Out-Null }

$props = 'UserPrincipalName','mail','proxyAddresses','objectGUID','mS-DS-ConsistencyGuid',
         'SamAccountName','DisplayName','Enabled','DistinguishedName','whenCreated','lastLogonTimestamp'

$params = @{ Filter = '*'; Properties = $props; ResultPageSize = 1000 }
if ($SearchBase) { $params.SearchBase = $SearchBase }
if ($Server)     { $params.Server     = $Server }

$usuarios = Get-ADUser @params
if ($SoloHabilitados) { $usuarios = $usuarios | Where-Object { $_.Enabled } }

$resultado = foreach ($u in $usuarios) {

    # ImmutableId desde objectGUID
    $immutableGuid = [System.Convert]::ToBase64String($u.ObjectGUID.ToByteArray())

    # ImmutableId desde mS-DS-ConsistencyGuid (si Entra Connect lo usa como sourceAnchor)
    $consistency = $u.'mS-DS-ConsistencyGuid'
    $immutableCons = if ($consistency) { [System.Convert]::ToBase64String([byte[]]$consistency) } else { "" }

    $proxies   = @($u.proxyAddresses)
    $primarySmtp = ($proxies | Where-Object { $_ -cmatch '^SMTP:' }) -replace '^SMTP:',''
    $aliases     = ($proxies | Where-Object { $_ -cmatch '^smtp:' }) -replace '^smtp:',''
    $x500        = ($proxies | Where-Object { $_ -match  '^x500:' })

    [PSCustomObject]@{
        SamAccountName          = $u.SamAccountName
        DisplayName             = $u.DisplayName
        UserPrincipalName       = $u.UserPrincipalName
        SufijoUPN               = ($u.UserPrincipalName -split '@')[-1]
        Mail                    = $u.mail
        PrimarySMTP             = ($primarySmtp -join ';')
        MailCoincideConPrimary  = if ($u.mail -and $primarySmtp) { $u.mail -eq ($primarySmtp | Select-Object -First 1) } else { $null }
        AliasSMTP               = ($aliases -join ';')
        X500                    = ($x500 -join ';')
        ProxyAddresses          = ($proxies -join ';')
        ObjectGUID              = $u.ObjectGUID
        ImmutableId_ObjectGUID  = $immutableGuid
        ImmutableId_Consistency = $immutableCons
        Enabled                 = $u.Enabled
        WhenCreated             = $u.whenCreated
        LastLogon               = if ($u.lastLogonTimestamp) { [DateTime]::FromFileTime($u.lastLogonTimestamp) } else { $null }
        DistinguishedName       = $u.DistinguishedName
    }
}

$resultado | Sort-Object UserPrincipalName |
    Export-Csv -Path $OutFile -NoTypeInformation -Encoding UTF8 -Delimiter ';'

Write-Host "Usuarios exportados: $($resultado.Count)" -ForegroundColor Green
Write-Host "Archivo: $OutFile" -ForegroundColor Cyan
