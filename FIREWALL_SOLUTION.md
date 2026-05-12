# 🔥 SOLUCIÓN: ERROR 6 (COULDNT_RESOLVE_HOST) EN LIBCURL

## 📌 Problema Identificado

El **Firewall de Windows** bloquea por defecto las conexiones salientes de ejecutables compilados con Clarion que usan libcurl.

**Síntomas:**
- ✅ El navegador se conecta sin problemas
- ✅ PowerShell `Invoke-WebRequest` funciona
- ❌ Libcurl desde Clarion da ERROR 6 (COULDNT_RESOLVE_HOST)
- ✅ Al desactivar el Firewall, funciona

## ✅ SOLUCIÓN PERMANENTE

### Opción 1: Regla para la carpeta específica del proyecto

Abre PowerShell **como Administrador** y ejecuta:

```powershell
New-NetFirewallRule -DisplayName "Clarion LibCurl - PostFile" `
  -Direction Outbound `
  -Program "C:\Clarion11\Examples\libcurl-master\examples\PostFile\*.exe" `
  -Action Allow `
  -Profile Any
```

### Opción 2: Regla para todo Clarion11 (Recomendado)

Más conveniente si desarrollas múltiples proyectos:

```powershell
New-NetFirewallRule -DisplayName "Clarion 11 - Desarrollo" `
  -Direction Outbound `
  -Program "C:\Clarion11\*" `
  -Action Allow `
  -Profile Any
```

### Opción 3: Mediante la interfaz gráfica

1. Abre "Windows Defender Firewall con seguridad avanzada"
2. Click en "Reglas de salida" (Outbound Rules)
3. Click en "Nueva regla..." (New Rule)
4. Selecciona "Programa" → Siguiente
5. Ingresa la ruta: `C:\Clarion11\*`
6. Selecciona "Permitir la conexión" → Siguiente
7. Aplica a: Dominio, Privado y Público → Siguiente
8. Nombre: "Clarion 11 - Desarrollo" → Finalizar

## 🔍 Verificar las reglas creadas

```powershell
Get-NetFirewallRule -DisplayName "*Clarion*" | 
  Select-Object DisplayName, Enabled, Direction, Action
```

## ❌ Eliminar regla (si es necesario)

```powershell
Remove-NetFirewallRule -DisplayName "Clarion 11 - Desarrollo"
```

## 📝 Notas Adicionales

- **No es necesario desactivar todo el Firewall**
- La regla permite solo conexiones salientes (más seguro)
- Aplica a todos los perfiles de red (casa, trabajo, público)
- Es permanente - solo se crea una vez

### 🔧 Cache DNS corrupto

Si libcurl deja de funcionar repentinamente (incluso con firewall desactivado):

**Causa:** Cache DNS de Windows corrupto  
**Síntoma:** PowerShell se conecta pero libcurl no  
**Solución:**

```powershell
ipconfig /flushdns
```

Luego reinicia tu aplicación Clarion. El cache DNS se limpiará y las conexiones volverán a funcionar.

## 🎯 Por qué ocurre esto

Windows Defender tiene una característica de protección que bloquea aplicaciones desconocidas de hacer consultas DNS o conexiones de red. Como los ejecutables de Clarion cambian constantemente durante el desarrollo, el sistema los marca como "no confiables".

La solución es crear una regla explícita en el Firewall que permita conexiones desde cualquier ejecutable en las carpetas de desarrollo de Clarion.

## ✅ Problema Resuelto

Después de crear la regla de firewall, todos los programas Clarion con libcurl funcionarán correctamente sin necesidad de:
- Ejecutar como Administrador
- Desactivar el Firewall
- Usar IPs directas
- Forzar IPv4

---

**Fecha de solución:** Abril 7, 2026  
**Problema:** Error 6 (COULDNT_RESOLVE_HOST) en libcurl  
**Causa:** Firewall de Windows bloqueando conexiones salientes  
**Solución:** Regla de firewall para permitir Clarion11
