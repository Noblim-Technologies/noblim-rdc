#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Prepara este PC Windows para acesso remoto pelo Noblim RDC.

.DESCRIPTION
  Ativa Area de Trabalho Remota (RDP, com NLA) e WinRM (usado no diagnostico),
  cria regras de firewall restritas e, opcionalmente, libera um usuario.
  Tudo e visivel e reversivel com -Desfazer. Rode como Administrador.

.EXAMPLE
  .\Noblim-Preparar-PC.ps1 -IPPermitido 192.168.1.0/24 -Usuario tecnico
  .\Noblim-Preparar-PC.ps1 -Desfazer
#>
param(
    [string]$IPPermitido = "LocalSubnet",  # IP, faixa (ex.: 192.168.1.0/24) ou LocalSubnet
    [string]$Usuario = "",                 # usuario a incluir em Usuarios da Area de Trabalho Remota
    [switch]$Desfazer
)

$ErrorActionPreference = "Stop"
$ts       = "HKLM:\System\CurrentControlSet\Control\Terminal Server"
$rdpTcp   = "$ts\WinStations\RDP-Tcp"
$pol      = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System"
$regraRdp = "Noblim RDC - RDP (3389)"
$regraWin = "Noblim RDC - WinRM HTTPS (5986)"
$grupoRdp = Get-LocalGroup -SID "S-1-5-32-555"   # funciona em qualquer idioma do Windows

function Info($m) { Write-Host "[Noblim] $m" -ForegroundColor Cyan }

if ($Desfazer) {
    Info "Desfazendo configuracao..."
    Set-ItemProperty -Path $ts -Name fDenyTSConnections -Value 1
    Remove-NetFirewallRule -DisplayName $regraRdp -ErrorAction SilentlyContinue
    Remove-NetFirewallRule -DisplayName $regraWin -ErrorAction SilentlyContinue
    Set-Item WSMan:\localhost\Service\Auth\Basic -Value $false -ErrorAction SilentlyContinue
    Get-ChildItem WSMan:\localhost\Listener -ErrorAction SilentlyContinue |
        Where-Object { $_.Keys -contains "Transport=HTTPS" } | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    Remove-ItemProperty -Path $pol -Name LocalAccountTokenFilterPolicy -ErrorAction SilentlyContinue
    Get-ChildItem Cert:\LocalMachine\My | Where-Object { $_.FriendlyName -eq "Noblim RDC WinRM" } | Remove-Item -Force -ErrorAction SilentlyContinue
    Disable-PSRemoting -Force -ErrorAction SilentlyContinue
    if ($Usuario) { Remove-LocalGroupMember -Group $grupoRdp -Member $Usuario -ErrorAction SilentlyContinue }
    Info "Pronto. RDP e WinRM desativados e regras removidas."
    return
}

Info "Ativando Area de Trabalho Remota com autenticacao NLA..."
Set-ItemProperty -Path $ts     -Name fDenyTSConnections  -Value 0
Set-ItemProperty -Path $rdpTcp -Name UserAuthentication  -Value 1
Set-Service -Name TermService -StartupType Automatic
Start-Service -Name TermService

Info "Ativando WinRM (usado pelo diagnostico)..."
Enable-PSRemoting -Force -SkipNetworkProfileCheck | Out-Null

Info "Criando listener HTTPS (5986) com certificado autoassinado e liberando login por senha..."
Set-Item WSMan:\localhost\Service\Auth\Basic -Value $true
Get-ChildItem Cert:\LocalMachine\My | Where-Object { $_.FriendlyName -eq "Noblim RDC WinRM" } | Remove-Item -Force -ErrorAction SilentlyContinue
$cert = New-SelfSignedCertificate -DnsName $env:COMPUTERNAME -FriendlyName "Noblim RDC WinRM" -CertStoreLocation Cert:\LocalMachine\My -NotAfter (Get-Date).AddYears(3)
Get-ChildItem WSMan:\localhost\Listener | Where-Object { $_.Keys -contains "Transport=HTTPS" } |
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
New-Item -Path WSMan:\localhost\Listener -Transport HTTPS -Address * -CertificateThumbPrint $cert.Thumbprint -Force | Out-Null
# Permite que contas locais administradoras facam diagnostico remoto (revertido por -Desfazer)
New-ItemProperty -Path $pol -Name LocalAccountTokenFilterPolicy -Value 1 -PropertyType DWord -Force | Out-Null

Info "Criando regras de firewall restritas a: $IPPermitido"
foreach ($r in @(
    @{ Nome = $regraRdp; Porta = 3389 },
    @{ Nome = $regraWin; Porta = 5986 })) {
    Remove-NetFirewallRule -DisplayName $r.Nome -ErrorAction SilentlyContinue
    New-NetFirewallRule -DisplayName $r.Nome -Direction Inbound -Action Allow `
        -Protocol TCP -LocalPort $r.Porta -RemoteAddress $IPPermitido -Profile Any | Out-Null
}

if ($Usuario) {
    Info "Liberando usuario '$Usuario' para acesso remoto..."
    Add-LocalGroupMember -Group $grupoRdp -Member $Usuario -ErrorAction SilentlyContinue
}

$ips = (Get-NetIPAddress -AddressFamily IPv4 |
        Where-Object { $_.IPAddress -notlike "127.*" -and $_.IPAddress -notlike "169.254.*" }).IPAddress -join ", "

Write-Host ""
Info "Concluido. Use no Noblim RDC o IP: $ips"
Write-Host "Aviso: nao exponha as portas 3389/5985 diretamente na internet. Use VPN." -ForegroundColor Yellow
Write-Host "Para desfazer: .\Noblim-Preparar-PC.ps1 -Desfazer" -ForegroundColor DarkGray
