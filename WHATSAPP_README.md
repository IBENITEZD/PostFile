# 📱 SendToWhatsApp - Envío de Archivos a WhatsApp vía Azure Blob Storage

Aplicación Clarion 11 que permite enviar **cualquier tipo de archivo** (PDF, Excel, Word, imágenes, etc.) a WhatsApp utilizando **Azure Blob Storage** y **Ultramsg API**.

## 🎯 Arquitectura

```
┌─────────────────────┐
│   Clarion App       │
│   (SendToWhatsApp)  │
└──────────┬──────────┘
           │
           │ 1. Upload de archivo
           ↓
┌─────────────────────┐
│  Azure Blob Storage │ ← Tu servidor actual (localhost:8085)
│  (Con SAS Token)    │
└──────────┬──────────┘
           │
           │ 2. Obtiene URL con SAS
           ↓
┌─────────────────────┐
│   Ultramsg API      │ ← API externa para WhatsApp
│   (ultramsg.com)    │
└──────────┬──────────┘
           │
           │ 3. Envía archivo
           ↓
       📱 WhatsApp
```

## ✨ Características

✅ **Integración completa con tu infraestructura actual** (Azure Blob Storage)  
✅ **Soporta múltiples tipos de archivo:** PDF, Excel, Word, PowerPoint, imágenes, audio, video  
✅ **Envía link seguro con SAS token** (el archivo no se descarga, se envía la URL)  
✅ **Mensaje personalizado** junto con el archivo  
✅ **Interfaz gráfica intuitiva** con validaciones  
✅ **Registro detallado** del proceso en tiempo real  
✅ **Manejo robusto de errores** con mensajes claros  

## 📋 Requisitos

### 1. Azure Blob Storage Server (Ya lo tienes ✅)
- Tu servidor actual en `http://localhost:8085/upload`
- Debe retornar JSON con campo `readUrl` (URL con SAS token)

### 2. Cuenta Ultramsg
- Registro en: https://ultramsg.com
- Plan básico desde $10/mes (1000 mensajes)
- Obtendrás:
  - **Instance ID** (ejemplo: `instance12345`)
  - **API Token** (ejemplo: `abcd1234...`)

### 3. Librerías Clarion
- `libcurl.clw` y `libcurl.lib` ✅ Ya las tienes
- `jFiles.clw` ✅ Ya la tienes

## 🚀 Configuración Rápida

### Paso 1: Crear cuenta en Ultramsg

1. Ve a https://ultramsg.com
2. Crea una cuenta gratuita o de pago
3. Conecta tu número de WhatsApp escaneando el QR
4. Anota tu **Instance ID** y **API Token**

### Paso 2: Configurar la aplicación

Edita las credenciales por defecto en el código o ingrésalas en la interfaz:

```clarion
! En MainWindow, línea ~90:
UltramsgInstance = 'instance12345'      ! ← Cambiar por tu Instance ID
UltramsgToken = 'tu_token_aqui'         ! ← Cambiar por tu API Token
```

### Paso 3: Compilar

```batch
# Abrir en Clarion 11 y compilar SendToWhatsApp.clw
# Asegurarse de tener referencias a:
# - libcurl.clw
# - jFiles.clw
```

## 📖 Modo de Uso

### Interfaz Gráfica

#### **Sección 1: ARCHIVO A ENVIAR**
- **Archivo:** Ruta del archivo (usa botón `...` para buscar)
- **ID Transacción:** Identificador de tu sistema
- **Núm. Documento:** Número de documento
- **Servidor Blob:** URL de tu servidor Azure Blob Storage

#### **Sección 2: DESTINO WHATSAPP**
- **Teléfono:** Número con código país (ejemplo: `+573001234567`)
  - ⚠️ **IMPORTANTE:** Debe incluir el signo `+` y código de país
  - Colombia: `+57`
  - México: `+52`
  - Argentina: `+54`
  - España: `+34`
  - USA: `+1`
- **Mensaje:** Texto que acompañará al archivo (máx. 500 caracteres)

#### **Sección 3: CONFIGURACIÓN ULTRAMSG**
- **Instance ID:** Tu instance de Ultramsg
- **API Token:** Tu token de autenticación (se oculta con PASSWORD)

#### **Botón Principal**
- **📤 SUBIR A BLOB Y ENVIAR A WHATSAPP:** Ejecuta el proceso completo

#### **Panel de Estado**
- Muestra progreso en tiempo real de cada paso
- Incluye mensajes de éxito/error detallados
- Formato Consolas para mejor legibilidad

## 🔄 Proceso Completo

Cuando presionas el botón principal, la aplicación ejecuta:

### **PASO 1/2: Subir a Azure Blob Storage**
```
🔄 Subiendo archivo...
   ├─ Conecta al servidor Blob
   ├─ Sube el archivo con multipart/form-data
   ├─ Recibe respuesta JSON con URL + SAS token
   └─ ✅ URL obtenida: https://storage.blob.core.windows.net/...?sv=...
```

### **PASO 2/2: Enviar a WhatsApp**
```
🔄 Enviando a WhatsApp...
   ├─ Conecta a Ultramsg API
   ├─ Envía URL del blob + mensaje + teléfono
   ├─ Ultramsg descarga el archivo y lo envía a WhatsApp
   └─ ✅ Mensaje enviado exitosamente
```

## 📤 Formato de Respuesta Esperada del Blob Server

Tu servidor Azure Blob debe retornar JSON similar a:

```json
{
  "ok": true,
  "container": "desarrollo",
  "blobName": "CE/2026/REPORTE_20260319_123456.PDF",
  "readUrl": "https://storageaccount.blob.core.windows.net/desarrollo/CE%2F2026%2FREPORTE_20260319_123456.PDF?sv=2022-11-02&ss=b&srt=sco&sp=r&se=2026-03-19T14:30:00Z&st=2026-03-19T13:30:00Z&spr=https&sig=xxxxxxxxxxxx",
  "expiresOn": "2026-03-19T14:30:00Z"
}
```

**Campos requeridos:**
- `readUrl`: URL completa del blob con SAS token

## 📝 Ejemplos de Uso

### Ejemplo 1: Enviar Factura PDF
```
Archivo: C:\Facturas\factura_12345.pdf
Teléfono: +573001234567
Mensaje: Estimado cliente, adjunto su factura #12345. Total: $1,250.00. Gracias por su compra.
```

### Ejemplo 2: Enviar Reporte Excel
```
Archivo: C:\Reportes\ventas_marzo_2026.xlsx
Teléfono: +573009876543
Mensaje: Reporte mensual de ventas - Marzo 2026. Favor revisar y confirmar.
```

### Ejemplo 3: Enviar Imagen
```
Archivo: C:\Productos\producto_nuevo.jpg
Teléfono: +573001112233
Mensaje: ¡Nuevo producto disponible! Precio especial de lanzamiento: $49.99
```

## 🔧 Tipos de Archivo Soportados

| Categoría | Extensiones | MIME Type |
|-----------|-------------|-----------|
| **Documentos** | PDF, DOC, DOCX, XLS, XLSX, PPT, PPTX, TXT | application/pdf, etc. |
| **Imágenes** | JPG, JPEG, PNG, GIF, BMP | image/jpeg, image/png |
| **Audio** | MP3, OGG, WAV | audio/mpeg, audio/ogg |
| **Video** | MP4, 3GP | video/mp4 |

**Límites de tamaño (Ultramsg):**
- Documentos: hasta 100 MB
- Imágenes: hasta 5 MB
- Audio: hasta 16 MB
- Video: hasta 16 MB

## ⚠️ Notas Importantes

### 1. Formato del Número de Teléfono
```
✅ CORRECTO:  +573001234567
❌ INCORRECTO: 3001234567
❌ INCORRECTO: 57 300 123 4567
❌ INCORRECTO: (300) 123-4567
```

### 2. SAS Token Expiration
- El SAS token del blob tiene tiempo de expiración
- Si el token expira antes de que WhatsApp descargue el archivo, el envío fallará
- Recomendado: SAS token con al menos 60 minutos de validez

### 3. Ultramsg Requirements
- Tu número de WhatsApp debe estar conectado y activo en Ultramsg
- El destinatario debe tener tu número guardado (para mejor entregabilidad)
- No enviar SPAM - WhatsApp puede bloquear tu número

### 4. Seguridad
- El API Token de Ultramsg se muestra con PASSWORD (oculto)
- Nunca compartas tu API Token públicamente
- El archivo se almacena en Azure Blob Storage (tu infraestructura)

## 🐛 Solución de Problemas

### Error: "No se pudo subir el archivo a Blob Storage"
✅ **Solución:**
- Verifica que el servidor `localhost:8085` esté corriendo
- Verifica la URL del servidor en la configuración
- Revisa que el archivo exista y tenga permisos de lectura

### Error: "No se pudo extraer URL del blob"
✅ **Solución:**
- El servidor debe retornar JSON con campo `readUrl`
- Verifica el formato de respuesta del servidor

### Error: "No se pudo enviar a WhatsApp"
✅ **Solución:**
- Verifica tus credenciales de Ultramsg
- Asegúrate de que tu instancia esté conectada y activa
- Verifica el formato del número de teléfono (con `+`)
- Verifica que el SAS token del blob no haya expirado

### Error: "SetSSLVerifyPeer falló" o "SetSSLVerifyHost falló"
✅ **Solución:**
- Problema con certificados SSL
- Ya está deshabilitada la verificación SSL en el código
- Si persiste, verifica la instalación de libcurl

## 💰 Costos Estimados

| Servicio | Costo |
|----------|-------|
| **Azure Blob Storage** | $0.0184/GB (~$2/mes para 100GB) |
| **Ultramsg** | $10-50/mes (1000-10000 mensajes) |
| **Total** | ~$12-52/mes |

## 📞 Soporte Ultramsg

- **Documentación:** https://docs.ultramsg.com
- **Dashboard:** https://ultramsg.com/dashboard
- **API Reference:** https://docs.ultramsg.com/api/post/send-document

## 🔐 Credenciales de Prueba

**⚠️ NO OLVIDES CAMBIAR ESTAS CREDENCIALES:**

```clarion
! En el código, buscar y reemplazar:
UltramsgInstance = 'instance12345'      ! ← TU INSTANCE REAL
UltramsgToken = 'tu_token_aqui'         ! ← TU TOKEN REAL
```

## 📚 Archivos Relacionados

- **SendToWhatsApp.clw** - Aplicación principal (este archivo)
- **UploadUI.clw** - Upload original a Blob Storage
- **Upload.clw** - Versión consola de upload
- **libcurl.clw** - Librería libcurl para Clarion
- **jFiles.clw** - Librería JSON para Clarion

## 🎓 Próximos Pasos

1. ✅ Crear cuenta en Ultramsg y obtener credenciales
2. ✅ Compilar SendToWhatsApp.clw
3. ✅ Configurar credenciales en la aplicación
4. ✅ Probar con un archivo de prueba a tu propio número
5. ✅ Integrar en tu sistema de facturación/reportes

## 📄 Licencia

Este código es parte de tu proyecto y puede ser usado libremente en tu organización.

---

**Desarrollado para Clarion 11 con libcurl**  
**Arquitectura: Azure Blob Storage + Ultramsg API**  
**Versión: 1.0**  
**Fecha: Marzo 2026**
