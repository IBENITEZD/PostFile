# Ejemplos de libcurl para Clarion 11

Colección de ejemplos desarrollados en Clarion 11 que demuestran el uso de la librería libcurl para operaciones HTTP: subida de archivos, envío de correos, mensajería WhatsApp, descarga de imágenes y verificación de servidores.

## 📋 Módulos incluidos

| Archivo | Descripción |
|---|---|
| `Upload.clw` | POST multipart — versión consola |
| `UploadUI.clw` | POST multipart — versión GUI (principal) |
| `PostFIle.clw` | POST simple con `TCurlClass.PostFile()` |
| `HealthCheck.clw` | GET `/health` + parse JSON anidado |
| `SendEmailAzure.clw` | Envío de correo vía Azure Logic Apps (adjuntos base64) |
| `SendToWhatsApp.clw` | Subida a Azure Blob + envío de link por WhatsApp |
| `ViewImageFromURL.clw` | Descarga y visualización de imagen HTTPS (Basic Auth) |
| `ReadBlobExample.clw` | Lectura de blob con URL SAS dinámica |
| `Test*.clw` | Diagnóstico de conectividad, firewall y SSL |

## 🎯 UploadUI — Funcionalidad principal

Sube archivos mediante HTTP POST multipart/form-data con los siguientes campos:

- **idtransaccion**: Identificador de la transacción (ej: "LAB")
- **numdocumento**: Número de documento (ej: "0100058495")
- **file**: El archivo a subir (MIME type detectado automáticamente)

### Equivalente curl

```bash
curl --location 'http://localhost:8085/upload?container=desarrollo&path=CE/2026' \
  --form 'idtransaccion="LAB"' \
  --form 'numdocumento="0100058495"' \
  --form 'file=@"C:\\Aenviar\\REPORTE.PDF"'
```

## 🖥️ UploadUI.clw - Interfaz Gráfica

### Componentes Principales

#### 1. Variables Globales
```clarion
GLO:FileName        - Ruta del archivo a enviar
GLO:IdTransaccion   - ID de transacción
GLO:NumDocumento    - Número de documento
GLO:ServerURL       - URL del servidor destino
GLO:StatusMsg       - Mensajes de estado y respuesta
```

#### 2. Ventana Principal (MainWindow)

**Controles de entrada:**
- Campo de texto para la ruta del archivo
- Botón "..." para abrir diálogo de selección de archivos
- Campo "ID Transacción" (32 caracteres)
- Campo "Núm. Documento" (32 caracteres)
- Campo "URL Servidor" (255 caracteres)

**Controles de acción:**
- Botón "SUBIR ARCHIVO" - Ejecuta el proceso de upload
- Botón "Limpiar" - Limpia mensajes de estado
- Botón "Salir" - Cierra la aplicación

**Panel de estado:**
- Área de texto con scroll vertical
- Solo lectura
- Muestra proceso y respuesta del servidor

#### 3. Valores Predeterminados

```clarion
ServerURL = 'http://localhost:8085/upload?container=desarrollo&path=CE/2026'
IdTransaccion = 'LAB'
NumDocumento = '0100058495'
FileName = 'C:\Aenviar\REPORTE.PDF'
```

### Flujo de Trabajo

#### Proceso de Upload (DoUpload)

1. **Inicialización**
   ```clarion
   curl.Init()  - Inicializa el objeto TCurlHttpClass
   ```

2. **Construcción del Formulario Multipart**
   
   Se agregan los campos uno por uno usando `FormAdd()` y `FormAddFile()`:
   
   - Campo `idtransaccion`: Texto plano
   - Campo `numdocumento`: Texto plano
   - Campo `file`: Archivo binario con tipo MIME `application/pdf`

3. **Validación de Errores**
   
   Cada operación `FormAdd` retorna un código `CURLFORMcode`:
   - `CURL_FORMADD_OK`: Éxito
   - Cualquier otro valor: Error (se muestra mensaje y se aborta)

4. **Envío de Datos**
   ```clarion
   res = curl.FormPost(CLIP(GLO:ServerURL), respfile)
   ```
   
   - Envía el formulario al servidor
   - Guarda la respuesta en `upload_response.txt`
   - Retorna código `CURLcode`

5. **Procesamiento de Respuesta**
   
   Si `res = CURLE_OK`:
   - Lee el archivo de respuesta con `ReadResponseFile()`
   - Muestra contenido en el panel de estado
   - Formato: `═══ RESPUESTA DEL SERVIDOR ═══`
   
   Si hay error:
   - Muestra mensaje de error con `curl.StrError(res)`

6. **Limpieza**
   ```clarion
   curl.FormFree()   - Libera memoria del formulario
   curl.Cleanup()    - Limpia recursos de curl
   ```

### Lectura de Respuesta (ReadResponseFile)

```clarion
ResponseText = curl::GetFileContents(pFileName)
```

- Utiliza la función helper de libcurl
- Lee el contenido completo del archivo
- Maneja errores (archivo no existe, vacío, etc.)
- Retorna el texto de respuesta

## 🔧 Validaciones

La aplicación valida:

1. ✅ Campo de archivo no vacío
2. ✅ Archivo existe en el sistema
3. ✅ ID de transacción ingresado
4. ✅ Número de documento ingresado
5. ✅ Cada campo del formulario se agregó correctamente
6. ✅ Respuesta del servidor recibida

## 📧 SendEmailAzure.clw

Envía correos electrónicos via Azure Logic Apps (HTTP trigger).

- Múltiples destinatarios y CC
- Archivos adjuntos en base64 (usa `StringTheory`)
- Conversión automática de texto plano a HTML
- Requiere URL del trigger de Azure Logic Apps

## 💬 SendToWhatsApp.clw

Flujo de dos pasos:
1. Sube archivo a Azure Blob Storage (POST multipart → obtiene SAS URL)
2. Envía la URL por WhatsApp vía servicio propio (POST JSON)

Campos adicionales: número de teléfono con código de país (ej: `+57XXXXXXXXXX`) y mensaje personalizado.

## 🏥 HealthCheck.clw

GET a `http://localhost:8085/health`. Parsea respuesta JSON con objeto anidado:

```json
{ "ok": true, "sql": { "connected": true } }
```

Usa `json.GetByName('sql')` para acceder sub-objetos. Guarda respuesta en `health_check_response.txt`.

## 🖼️ ViewImageFromURL.clw

Descarga imagen desde URL HTTPS y la muestra en ventana Clarion.

- Detección automática de extensión desde URL
- Soporte opcional de autenticación Basic Auth (`curl.SetUserPwd()`)
- Descarga a archivo temporal en `%TEMP%`
- Limpia archivo temporal al cerrar la ventana
- Métodos SSL: `SetSSLVerifyPeer`, `SetSSLVerifyHost`, `SetSSLVersion`

## 📦 Dependencias

### DLLs Requeridas

Deben estar en la misma carpeta que el ejecutable:

- **libcurl.dll** (985 KB) - Cliente HTTP/HTTPS
- **libssl-1_1.dll** (481 KB) - Soporte SSL/TLS
- **libcrypto-1_1.dll** (2.35 MB) - Funciones criptográficas
- **ClaRUN.dll** (1.78 MB) - Runtime de Clarion

### Archivos del Proyecto

- `UploadUI.clw` - Código fuente
- `UploadUI.cwproj` - Archivo de proyecto
- `UploadUI_C11.sln` - Solución para Clarion 11
- `libcurl.inc` - Archivo de inclusión con definiciones

## 🚀 Compilación

### Desde Clarion IDE

1. Abrir Clarion 11
2. File → Open → Project/Solution
3. Seleccionar `UploadUI_C11.sln`
4. Build → Build Solution (F7)

### Desde Línea de Comandos

```powershell
& "C:\Windows\Microsoft.NET\Framework\v4.0.30319\MSBuild.exe" `
  UploadUI.cwproj `
  /p:Configuration=Debug `
  /p:ClarionBinPath="C:\Clarion11\Bin"
```

## 📝 Uso

1. Ejecutar `UploadUI.exe`
2. Seleccionar archivo PDF con el botón "..."
3. Verificar/modificar ID de transacción
4. Verificar/modificar número de documento
5. Verificar/modificar URL del servidor
6. Hacer clic en "SUBIR ARCHIVO"
7. Observar el proceso en el panel de estado
8. Ver respuesta del servidor en pantalla

## 🔍 Códigos de Estado

### CURLcode (Resultado de operación)

- `CURLE_OK (0)` - Operación exitosa
- `CURLE_COULDNT_CONNECT (7)` - No se pudo conectar al servidor
- `CURLE_OPERATION_TIMEDOUT (28)` - Timeout de operación
- `CURLE_HTTP_RETURNED_ERROR (22)` - Error HTTP (4xx, 5xx)

### CURLFORMcode (Resultado de FormAdd)

- `CURL_FORMADD_OK (0)` - Campo agregado exitosamente
- `CURL_FORMADD_MEMORY (1)` - Error de memoria
- `CURL_FORMADD_OPTION_TWICE (2)` - Opción duplicada
- `CURL_FORMADD_NULL (3)` - Parámetro nulo

## 🛠️ Personalización

### Cambiar URL del servidor

Modificar en el código:
```clarion
ServerURL = 'http://tu-servidor:puerto/ruta?parametros'
```

### Agregar más campos al formulario

En el procedimiento `DoUpload()`:
```clarion
formcode = curl.FormAdd('nuevo_campo', 'valor')
IF formcode <> CURL_FORMADD_OK
  ! Manejo de error
END
```

### Cambiar tipo de archivo

Modificar el tercer parámetro de `FormAddFile()`:
```clarion
formcode = curl.FormAddFile('file', CLIP(GLO:FileName), 'image/jpeg')
```

Tipos MIME comunes:
- PDF: `application/pdf`
- JPEG: `image/jpeg`
- PNG: `image/png`
- XML: `application/xml`
- JSON: `application/json`

## 📄 Archivos Generados

| Archivo | Generado por |
|---|---|
| `upload_response.txt` | UploadUI, Upload |
| `blob_response.txt` | ReadBlobExample |
| `health_check_response.txt` | HealthCheck |
| `%TEMP%\clarion_temp_image.*` | ViewImageFromURL (eliminado al cerrar) |

## ⚠️ Solución de Problemas

### Error: "No encuentra libcrypto o libssl"

**Solución:** Copiar las DLLs de OpenSSL a la carpeta del ejecutable:
```powershell
Copy-Item "C:\Clarion11\Examples\libcurl-master\bin\*.dll" -Destination "."
```

### Error: "El archivo no existe"

**Solución:** Verificar que la ruta del archivo sea correcta y el archivo exista

### Error: `CURLE_COULDNT_CONNECT (6)` o `CURLE_COULDNT_RESOLVE_HOST`

El Firewall de Windows bloquea conexiones salientes de libcurl por defecto.

**Solución** — ejecutar en PowerShell como Administrador:
```powershell
New-NetFirewallRule -DisplayName "Clarion 11 - Desarrollo" `
  -Direction Outbound -Program "C:\Clarion11\*" `
  -Action Allow -Profile Any
```
O ejecutar `CreateFirewallRule.ps1` (incluido en este directorio).

### Error: "Could not connect to server"

**Solución:** 
- Verificar que el servidor esté ejecutándose en `localhost:8085`
- Verificar la URL y puerto
- Verificar regla de firewall (ver arriba)

## 📚 Referencias

- [libcurl Documentation](https://curl.se/libcurl/)
- [Clarion Language Reference](https://www.softvelocity.com/)
- [HTTP Multipart Form Data](https://www.w3.org/TR/html401/interact/forms.html#h-17.13.4)

## 👥 Autor

Proyecto desarrollado para demostración de libcurl en Clarion 11.

## 📅 Versión

- **Versión:** 1.0
- **Fecha:** Febrero 2026
- **Clarion:** 11.0
- **libcurl:** Compatible con versiones 7.x+

---

**Nota:** Este proyecto es un ejemplo educativo de cómo integrar libcurl con Clarion para operaciones HTTP POST con archivos.
