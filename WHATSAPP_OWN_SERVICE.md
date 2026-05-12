# 📱 SendToWhatsApp - Usando tu Servicio Propio de WhatsApp

Aplicación Clarion 11 actualizada para usar **tu servicio propio de WhatsApp** en lugar de APIs externas.

## 🎯 Arquitectura Simplificada

```
┌─────────────────────┐
│   Clarion App       │
│   (SendToWhatsApp)  │
└──────────┬──────────┘
           │
           │ 1. Upload de archivo
           ↓
┌─────────────────────┐
│  Azure Blob Storage │ ← localhost:8085
│  (Con SAS Token)    │
└──────────┬──────────┘
           │
           │ 2. Obtiene URL con SAS
           ↓
┌─────────────────────┐
│  TU SERVICIO PROPIO │ ← localhost:8085/whatsapp/send-file
│  WhatsApp API       │
└──────────┬──────────┘
           │
           │ 3. Envía archivo
           ↓
       📱 WhatsApp
```

## ✨ Tu API de WhatsApp

### **Endpoint:**
```
POST http://localhost:8085/whatsapp/send-file
```

### **Headers:**
```
Content-Type: application/json
```

### **Body (JSON):**
```json
{
    "to": "+573116800819",
    "fileUrl": "https://blobdxlab.blob.core.windows.net/desarrollo/2026/IART/2026-03-12T02-57-36-483Z_TEST_PDF.pdf",
    "fileName": "curriculum.pdf",
    "caption": "Aquí está mi CV"
}
```

### **Ejemplo CURL:**
```bash
curl --location 'http://localhost:8085/whatsapp/send-file' \
--header 'Content-Type: application/json' \
--data '{
    "to": "+573116800819",
    "fileUrl": "https://blobdxlab.blob.core.windows.net/desarrollo/2026/IART/documento.pdf",
    "fileName": "curriculum.pdf",
    "caption": "Aquí está mi CV"
  }'
```

## 📝 Implementación en Clarion

### **Procedimiento Principal:**

```clarion
SendToWhatsAppOwnService      PROCEDURE(STRING pFileUrl, STRING pPhone, STRING pCaption, STRING pFileName)
!Envía un archivo a WhatsApp usando tu servicio propio
!Retorna: TRUE si fue exitoso, FALSE si hubo error

curl                          TCurlHttpClass
res                           CURLcode
jsonBody                      STRING(2048)
respfile                      STRING(256)

  CODE
  curl.Init()
  
  ! Configurar SSL
  curl.SetSSLVerifyHost(FALSE)
  curl.SetSSLVerifyPeer(FALSE)
  curl.SetSSLVersion(CURL_SSLVERSION_DEFAULT)
  
  ! Construir JSON body
  jsonBody = '{' & |<13,10>
             '  "to": "'& CLIP(pPhone) &'",' & |<13,10>
             '  "fileUrl": "'& CLIP(pFileUrl) &'",' & |<13,10>
             '  "fileName": "'& CLIP(pFileName) &'",' & |<13,10>
             '  "caption": "'& CLIP(pCaption) &'"' & |<13,10>
             '}'
  
  ! Configurar headers para JSON
  curl.AddHeader('Content-Type: application/json')
  
  ! Ejecutar POST
  respfile = 'whatsapp_response.json'
  res = curl.Post('http://localhost:8085/whatsapp/send-file', jsonBody, respfile)
  
  IF res = CURLE_OK
    ! Éxito
    RETURN TRUE
  ELSE
    ! Error
    RETURN FALSE
  END
  
  curl.Cleanup()
```

## 🚀 Configuración

### **Paso 1: Verificar tu servicio WhatsApp**

Asegúrate de que tu servicio esté corriendo en:
```
http://localhost:8085/whatsapp/send-file
```

### **Paso 2: Configurar URL en la aplicación**

En la interfaz, sección **"3. SERVICIO WHATSAPP"**:
```
URL Servicio: http://localhost:8085/whatsapp/send-file
```

O en el código (línea ~73):
```clarion
WhatsAppServiceURL = 'http://localhost:8085/whatsapp/send-file'
```

### **Paso 3: Probar**

1. Ejecutar SendToWhatsApp.exe
2. Seleccionar un archivo
3. Ingresar número de teléfono con `+` (ejemplo: `+573116800819`)
4. Escribir mensaje
5. Presionar "📤 SUBIR A BLOB Y ENVIAR A WHATSAPP"

## ✅ Ventajas de Tu Servicio Propio

✅ **Sin costos externos** - No pagas por Ultramsg, Twilio, etc.  
✅ **Control total** - Tú administras todo el flujo  
✅ **Sin límites** - No hay restricciones de mensajes/mes  
✅ **Personalizable** - Puedes agregar lógica adicional  
✅ **Mismo servidor** - Todo en localhost:8085  
✅ **JSON simple** - No requiere multipart/form-data  

## 🔄 Flujo Completo

### **Paso 1: Upload a Blob Storage**
```
POST http://localhost:8085/upload?container=desarrollo&path=CE/2026
Content-Type: multipart/form-data

- idtransaccion: LAB
- numdocumento: 0100058495
- file: [archivo PDF]

↓ Respuesta:
{
  "ok": true,
  "readUrl": "https://blobdxlab.blob.core.windows.net/desarrollo/CE/2026/archivo.pdf?sv=..."
}
```

### **Paso 2: Envío a WhatsApp**
```
POST http://localhost:8085/whatsapp/send-file
Content-Type: application/json

{
  "to": "+573116800819",
  "fileUrl": "https://blobdxlab.blob.core.windows.net/desarrollo/CE/2026/archivo.pdf?sv=...",
  "fileName": "factura.pdf",
  "caption": "Su factura adjunta"
}

↓ Tu servicio WhatsApp:
1. Recibe la solicitud
2. Descarga el archivo desde fileUrl (con SAS token)
3. Envía a WhatsApp usando tu integración
4. Retorna respuesta
```

## 📋 Campos del JSON Request

| Campo | Tipo | Requerido | Descripción | Ejemplo |
|-------|------|-----------|-------------|---------|
| `to` | string | ✅ Sí | Número de teléfono con código país | `"+573116800819"` |
| `fileUrl` | string | ✅ Sí | URL completa del archivo en Blob Storage | `"https://blob.../archivo.pdf?sv=..."` |
| `fileName` | string | ✅ Sí | Nombre del archivo a mostrar en WhatsApp | `"factura_12345.pdf"` |
| `caption` | string | ✅ Sí | Mensaje que acompaña al archivo | `"Su factura adjunta"` |

## 🔧 Personalización

### **Cambiar URL del servicio:**

Si tu servicio está en otra URL/puerto:

```clarion
! En producción, por ejemplo:
WhatsAppServiceURL = 'https://api.miempresa.com/whatsapp/send-file'

! O con autenticación:
WhatsAppServiceURL = 'https://api.miempresa.com/v1/whatsapp/send-file'
curl.AddHeader('Authorization: Bearer tu_token_aqui')
```

### **Agregar campos adicionales al JSON:**

Si tu servicio requiere campos extra:

```clarion
jsonBody = '{' & |<13,10>
           '  "to": "'& CLIP(pPhone) &'",' & |<13,10>
           '  "fileUrl": "'& CLIP(pFileUrl) &'",' & |<13,10>
           '  "fileName": "'& CLIP(pFileName) &'",' & |<13,10>
           '  "caption": "'& CLIP(pCaption) &'",' & |<13,10>
           '  "priority": "high",' & |<13,10>           ! ← Campo adicional
           '  "senderId": "sistema_facturacion"' & |<13,10>  ! ← Campo adicional
           '}'
```

### **Manejar respuesta JSON:**

Si tu servicio retorna datos útiles:

```clarion
IF res = CURLE_OK
  jsonResponse = ReadResponseFile('whatsapp_response.json')
  
  ! Parsear respuesta con jFiles
  json.Start()
  json.LoadString(jsonResponse)
  
  messageId = json.GetValueByName('messageId')
  status = json.GetValueByName('status')
  
  GLO:StatusMsg = CLIP(GLO:StatusMsg) & 'Message ID: ' & CLIP(messageId) & '<13,10>'
  GLO:StatusMsg = CLIP(GLO:StatusMsg) & 'Status: ' & CLIP(status) & '<13,10>'
END
```

## 🐛 Depuración

### **Ver JSON enviado:**

El JSON se muestra en el panel de estado después de enviar:

```
JSON Request: {
  "to": "+573116800819",
  "fileUrl": "https://...",
  "fileName": "factura.pdf",
  "caption": "Su factura"
}
```

### **Ver respuesta del servicio:**

La respuesta también se muestra:

```
Respuesta del servicio WhatsApp: {"success": true, "messageId": "ABC123"}
```

### **Errores comunes:**

| Error | Causa | Solución |
|-------|-------|----------|
| `Connection refused` | Servicio no está corriendo | Iniciar tu servicio WhatsApp |
| `Error en Post: ...` | URL incorrecta | Verificar URL del servicio |
| `404 Not Found` | Endpoint incorrecto | Verificar ruta `/whatsapp/send-file` |
| `400 Bad Request` | JSON malformado | Verificar formato del JSON |
| `500 Internal Server Error` | Error en tu servicio | Revisar logs de tu servicio |

## 📊 Comparación: Antes vs Ahora

### **ANTES (Ultramsg):**
```
Clarion → Blob Storage → Ultramsg API ($$$) → WhatsApp
                        (API externa de pago)
```

**Requería:**
- ❌ Cuenta Ultramsg ($10-50/mes)
- ❌ Instance ID y API Token
- ❌ FormPost multipart/form-data
- ❌ Límites de mensajes

### **AHORA (Tu servicio):**
```
Clarion → Blob Storage → TU Servicio (GRATIS) → WhatsApp
                        (Tu propia API)
```

**Requiere:**
- ✅ Solo tu servicio corriendo
- ✅ POST JSON simple
- ✅ Sin límites
- ✅ Control total

## 🎯 Próximos Pasos

1. ✅ Asegurarte de que tu servicio WhatsApp esté corriendo
2. ✅ Compilar SendToWhatsApp.clw actualizado
3. ✅ Probar con un archivo pequeño primero
4. ✅ Verificar que el SAS token tenga tiempo suficiente (60+ minutos)
5. ✅ Integrar en tu sistema de facturación

## 🔗 Integración en tu Sistema

Ahora puedes llamar fácilmente desde cualquier parte de tu sistema:

```clarion
! Ejemplo: Desde módulo de facturación
GenerarYEnviarFactura         PROCEDURE(STRING pNumFactura, STRING pClientePhone)
blobUrl                       STRING(512)
mensaje                       STRING(500)

  CODE
  ! 1. Generar PDF
  pdfFile = GenerarPDFFactura(pNumFactura)
  
  ! 2. Subir a Blob
  blobUrl = UploadToBlobStorage(pdfFile, 'facturas', '2026', pNumFactura, 'CLI001')
  
  ! 3. Enviar a WhatsApp
  mensaje = 'Estimado cliente, adjunto factura ' & CLIP(pNumFactura)
  
  IF SendToWhatsAppOwnService(blobUrl, pClientePhone, mensaje, 'factura.pdf')
    MESSAGE('Factura enviada!','Éxito',ICON:Asterisk)
  END
```

---

**✨ Tu solución ahora es completamente autónoma y sin dependencias externas de pago** 🎉

**Desarrollado para Clarion 11 con libcurl**  
**Arquitectura: Azure Blob Storage + Tu Servicio WhatsApp Propio**  
**Versión: 2.0 (Servicio Propio)**  
**Fecha: Marzo 2026**
