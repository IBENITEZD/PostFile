# ==============================================================================
# CREAR REGLA DE FIREWALL PARA CLARION 11 + LIBCURL
# ==============================================================================
#
# Este script crea una regla permanente en el Firewall de Windows para permitir
# que todos los programas compilados con Clarion 11 puedan hacer conexiones
# salientes (HTTPS, HTTP, etc.) usando libcurl.
#
# INSTRUCCIONES:
# 1. Click derecho en este archivo → "Ejecutar con PowerShell"
# 2. Si aparece error, cierra y ejecuta PowerShell como Administrador
# 3. Navega a esta carpeta: cd "C:\Clarion11\Examples\libcurl-master\examples\PostFile"
# 4. Ejecuta: .\CreateFirewallRule.ps1
#
# ==============================================================================

Write-Host ""
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "  CONFIGURAR FIREWALL PARA CLARION 11 + LIBCURL" -ForegroundColor Cyan
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""

# Verificar si se está ejecutando como Administrador
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    Write-Host "❌ ERROR: Este script requiere privilegios de Administrador" -ForegroundColor Red
    Write-Host ""
    Write-Host "SOLUCIÓN:" -ForegroundColor Yellow
    Write-Host "1. Click derecho en PowerShell → Ejecutar como administrador" -ForegroundColor White
    Write-Host "2. Navega a: cd `"$PSScriptRoot`"" -ForegroundColor White
    Write-Host "3. Ejecuta: .\CreateFirewallRule.ps1" -ForegroundColor White
    Write-Host ""
    Write-Host "Presiona cualquier tecla para salir..." -ForegroundColor Gray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}

Write-Host "✅ Ejecutando como Administrador" -ForegroundColor Green
Write-Host ""

# Verificar si la regla ya existe
$ruleName = "Clarion 11 - Desarrollo"
$existingRule = Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue

if ($existingRule) {
    Write-Host "⚠️  La regla '$ruleName' ya existe" -ForegroundColor Yellow
    Write-Host ""
    $response = Read-Host "¿Deseas recrearla? (S/N)"
    
    if ($response -eq "S" -or $response -eq "s") {
        Write-Host ""
        Write-Host "🗑️  Eliminando regla existente..." -ForegroundColor Yellow
        Remove-NetFirewallRule -DisplayName $ruleName
        Write-Host "✅ Regla eliminada" -ForegroundColor Green
    } else {
        Write-Host ""
        Write-Host "❌ Operación cancelada" -ForegroundColor Red
        Write-Host ""
        Write-Host "Presiona cualquier tecla para salir..." -ForegroundColor Gray
        $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
        exit 0
    }
}

Write-Host ""
Write-Host "📝 Creando regla de firewall..." -ForegroundColor Cyan
Write-Host ""
Write-Host "   Nombre: $ruleName" -ForegroundColor White
Write-Host "   Dirección: Saliente (Outbound)" -ForegroundColor White
Write-Host "   Programa: C:\Clarion11\*" -ForegroundColor White
Write-Host "   Acción: Permitir" -ForegroundColor White
Write-Host "   Perfiles: Todos (Dominio, Privado, Público)" -ForegroundColor White
Write-Host ""

try {
    New-NetFirewallRule `
        -DisplayName $ruleName `
        -Description "Permite conexiones salientes HTTP/HTTPS desde aplicaciones Clarion 11 que usan libcurl" `
        -Direction Outbound `
        -Program "C:\Clarion11\*" `
        -Action Allow `
        -Profile Any `
        -Enabled True | Out-Null
    
    Write-Host "✅✅✅ ¡REGLA CREADA EXITOSAMENTE! ✅✅✅" -ForegroundColor Green
    Write-Host ""
    Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Ahora todos los programas Clarion 11 con libcurl podrán" -ForegroundColor White
    Write-Host "hacer conexiones salientes sin problemas." -ForegroundColor White
    Write-Host ""
    Write-Host "No es necesario:" -ForegroundColor Yellow
    Write-Host "  ❌ Ejecutar como Administrador" -ForegroundColor White
    Write-Host "  ❌ Desactivar el Firewall" -ForegroundColor White
    Write-Host "  ❌ Configuraciones especiales" -ForegroundColor White
    Write-Host ""
    Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
    Write-Host ""
    
    # Mostrar la regla creada
    Write-Host "📋 Detalles de la regla:" -ForegroundColor Cyan
    Write-Host ""
    Get-NetFirewallRule -DisplayName $ruleName | 
        Select-Object DisplayName, Enabled, Direction, Action, Profile |
        Format-List
    
} catch {
    Write-Host "❌ ERROR al crear la regla:" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Write-Host ""
}

Write-Host ""
Write-Host "Presiona cualquier tecla para salir..." -ForegroundColor Gray
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
