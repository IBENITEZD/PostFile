# Consumo de API blob/read-url con libcurl en Clarion - Guía Completa

## Descripción

Este documento explica cómo consumir el endpoint `blob/read-url` usando libcurl en Clarion con parámetros dinámicos.

## Comando curl Original

```bash
curl --location 'http://localhost:8085/blob/read-url?container=desarrollo&blobName=2026%2FORD%2F2026-02-24T20-29-20-455Z_Comprobante_Pago.pdf&minutes=15' \
--header 'Content-Type: application/json'
```

## Respuesta del Servidor

El servicio retorna un JSON con la siguiente estructura en caso de éxito:

```json
{
    "ok": true,
    "container": "desarrollo",
    "blobName": "2026/ORD/2026-02-24T20-29-20-455Z_Comprobante_Pago.pdf",
    "readUrl": "https://blobdxlab.blob.core.windows.net/desarrollo/2026%2FORD%2F2026-02-24T20-29-20-455Z_Comprobante_Pago.pdf?sv=2021-06-08&se=2026-02-24T21%3A35%3A27Z&sr=b&sp=r&sig=...",
    "expiresOn": "2026-02-24T21:35:27.475Z"
}
```

## Implementación en Clarion

### Archivos Creados

1. **ReadBlobExample.clw** - Ejemplo standalone completo con parámetros dinámicos
2. **ReadBlobUrlProcedures.txt** - Procedimientos listos para copiar a UploadUI.clw
3. **UploadUI.clw** - Tiene declarados los procedimientos en el MAP

### Uso con Parámetros Dinámicos (Recomendado)

```clarion
! Declarar los parámetros
Container     CSTRING(100)
BlobName      CSTRING(256)
Minutes       LONG
BlobUrl       STRING(512)
Response      STRING(8192)
ParsedResult  STRING(2048)

! Asignar valores a los parámetros
Container = 'desarrollo'
BlobName = '2026/ORD/2026-02-24T20-29-20-455Z_Comprobante_Pago.pdf'
Minutes = 15

! Construir URL dinámicamente con codificación automática
BlobUrl = BuildBlobUrl(Container, BlobName, Minutes)

! Realizar la petición GET
Response = ReadBlobUrl(BlobUrl)

! Parsear y mostrar los datos extraídos
ParsedResult = ParseBlobResponse(Response)
MESSAGE(CLIP(ParsedResult), 'Información del Blob', ICON:Asterisk)
```

### Salida Formateada

El procedimiento `ParseBlobResponse` retorna una salida formateada:

```
═══ DATOS DEL BLOB ═══

Estado: ✓ Exitoso

Contenedor: desarrollo
Archivo: 2026/ORD/2026-02-24T20-29-20-455Z_Comprobante_Pago.pdf

═══ URL DE LECTURA ═══
https://blobdxlab.blob.core.windows.net/desarrollo/2026%2FORD%2F...

Expira: 2026-02-24T21:35:27.475Z
```

## Procedimientos Disponibles

### 1. BuildBlobUrl(pContainer, pBlobName, pMinutes) → STRING

Construye la URL del endpoint blob/read-url con los parámetros proporcionados.

**Parámetros:**
- `pContainer` (STRING): Nombre del contenedor (ej: 'desarrollo')
- `pBlobName` (STRING): Nombre/ruta del blob (ej: '2026/ORD/archivo.pdf')
- `pMinutes` (LONG): Minutos de validez de la URL SAS (ej: 15)

**Retorna:** URL completa con parámetros codificados

**Ejemplo:**
```clarion
BlobUrl = BuildBlobUrl('desarrollo', '2026/ORD/archivo.pdf', 15)
! Resultado: http://localhost:8085/blob/read-url?container=desarrollo&blobName=2026%2FORD%2Farchivo.pdf&minutes=15
```

### 2. UrlEncode(pText) → STRING

Codifica caracteres especiales en formato URL según RFC 3986.

**Codificaciones principales:**
- `/` → `%2F`
- `:` → `%3A`
- ` ` (espacio) → `%20`
- `-` → Sin codificar (carácter seguro)
- `_` → Sin codificar (carácter seguro)
- `.` → Sin codificar (carácter seguro)
- `~` → Sin codificar (carácter seguro)

**Ejemplo:**
```clarion
Encoded = UrlEncode('2026/ORD/archivo comprobante.pdf')
! Resultado: 2026%2FORD%2Farchivo%20comprobante.pdf
```

### 3. ReadBlobUrl(pBlobUrl) → STRING

Realiza una petición GET al endpoint y retorna la respuesta JSON.

**Parámetros:**
- `pBlobUrl` (STRING): URL completa del endpoint

**Retorna:** Respuesta JSON del servidor o mensaje de error

**Características:**
- Agrega header `Content-Type: application/json`
- Soporta redirecciones (--location)
- Guarda respuesta en archivo temporal `blob_response.txt`
- Manejo de errores con mensajes descriptivos

### 4. ParseBlobResponse(pJsonResponse) → STRING

Parsea la respuesta JSON y extrae la información del blob.

**Parámetros:**
- `pJsonResponse` (STRING): Respuesta JSON del servidor

**Retorna:** String formateado con la información extraída

**Campos extraídos:**
- `ok`: Estado de la operación (true/false)
- `container`: Nombre del contenedor
- `blobName`: Nombre completo del archivo
- `readUrl`: URL SAS firmada para descargar el blob
- `expiresOn`: Fecha y hora de expiración de la URL

## Detalles Técnicos de la Implementación

### ReadBlobUrl - Flujo de Ejecución

1. **Inicialización**
   ```clarion
   curl.Init()
   ```

2. **Configuración de Headers**
   ```clarion
   headers &= NEW CurlSList
   headers.Append('Content-Type: application/json')
   ```

3. **Configuración de Opciones CURL**
   ```clarion
   curl.SetOpt(CURLOPT_URL, CLIP(pBlobUrl))
   curl.SetOpt(CURLOPT_FOLLOWLOCATION, 1)
   curl.SetOpt(CURLOPT_HTTPHEADER, headers)
   curl.SetOpt(CURLOPT_WRITEDATA, respfile)
   ```

4. **Ejecución**
   ```clarion
   res = curl.EasyPerform()
   ```

5. **Manejo de Respuesta**
   ```clarion
   IF res = CURLE_OK
     ResponseText = ReadResponseFile(respfile)
   ELSE
     ResponseText = 'Error en petición GET: ' & curl.StrError(res)
   END
   ```

6. **Limpieza**
   ```clarion
   DISPOSE(headers)
   curl.Cleanup()
   ```

### Equivalencias curl ↔ libcurl

| Opción curl | Equivalente libcurl | Valor |
|-------------|---------------------|-------|
| `--location` | `CURLOPT_FOLLOWLOCATION` | 1 (TRUE) |
| `--header 'Content-Type: application/json'` | `CURLOPT_HTTPHEADER` + `CurlSList.Append()` | Lista de headers |
| URL con parámetros | `CURLOPT_URL` | String completo con query params |

## Integración con UploadUI.clw

Para integrar estos procedimientos en UploadUI.clw:

1. **Ya está declarado en el MAP** (líneas 14-17):
   ```clarion
   MAP
     ReadBlobUrl(STRING pBlobUrl), STRING
     ParseBlobResponse(STRING pJsonResponse), STRING
     BuildBlobUrl(STRING pContainer, STRING pBlobName, LONG pMinutes), STRING
     UrlEncode(STRING pText), STRING
   END
   ```

2. **Copiar los procedimientos** desde `ReadBlobUrlProcedures.txt` al final de `UploadUI.clw`

3. **Usar desde la ventana principal**:
   ```clarion
   ! En el código del botón
   OF ?BtnReadBlob
     Container = 'desarrollo'
     BlobName = '2026/ORD/archivo.pdf'
     Minutes = 15
     
     BlobUrl = BuildBlobUrl(Container, BlobName, Minutes)
     Response = ReadBlobUrl(BlobUrl)
     ParsedResult = ParseBlobResponse(Response)
     
     MESSAGE(CLIP(ParsedResult), 'Blob Info', ICON:Asterisk)
   ```

## Ejemplos de Uso

### Ejemplo 1: Búsqueda de Blob Específico

```clarion
! Parámetros construidos dinámicamente
IdTransaccion   CSTRING(10)
NumDocumento    CSTRING(20)
FechaDocumento  CSTRING(20)

IdTransaccion = 'ORD'
NumDocumento = '0100058495'
FechaDocumento = '2026-02-24T20-29-20-455Z'

! Construir el nombre del blob
BlobName = '2026/' & CLIP(IdTransaccion) & '/' & CLIP(FechaDocumento) & '_Comprobante_Pago.pdf'

! Obtener URL de lectura
BlobUrl = BuildBlobUrl('desarrollo', BlobName, 15)
Response = ReadBlobUrl(BlobUrl)
ParsedInfo = ParseBlobResponse(Response)
```

### Ejemplo 2: Validación y Manejo de Errores

```clarion
IF ~Container OR ~BlobName
  MESSAGE('Debe especificar container y blobName', 'Error', ICON:Exclamation)
  CYCLE
END

IF Minutes < 1 OR Minutes > 1440
  MESSAGE('Minutes debe estar entre 1 y 1440', 'Error', ICON:Exclamation)
  CYCLE
END

BlobUrl = BuildBlobUrl(Container, BlobName, Minutes)
Response = ReadBlobUrl(BlobUrl)

! Verificar si hay error en la respuesta
IF INSTRING('Error', Response, 1, 1)
  MESSAGE(CLIP(Response), 'Error en Petición', ICON:Hand)
ELSE
  ParsedInfo = ParseBlobResponse(Response)
  MESSAGE(CLIP(ParsedInfo), 'Éxito', ICON:Asterisk)
END
```

### Ejemplo 3: Extraer Solo la URL de Lectura

```clarion
json      JSONClass
str       &STRING
ReadUrl   STRING(512)

! Obtener respuesta
Response = ReadBlobUrl(BuildBlobUrl(Container, BlobName, Minutes))

! Parsear solo para extraer readUrl
str &= NEW STRING(SIZE(Response))
str = Response
json.Start()
json.SetTagCase(jf:CaseAsIs)
json.LoadString(str)

ReadUrl = json.GetValueByName('readUrl')

! Usar la URL (por ejemplo, abrirla en navegador)
RUN('explorer.exe ' & CLIP(ReadUrl))

DISPOSE(str)
```

## Notas Importantes

1. **Codificación de URL**: Los caracteres especiales en el blobName se codifican automáticamente con `UrlEncode()`. No es necesario codificarlos manualmente.

2. **Respuesta**: La respuesta del servidor se guarda temporalmente en `blob_response.txt` y luego se lee en memoria.

3. **Manejo de Errores**: El procedimiento verifica el código de retorno `CURLcode` y devuelve mensajes de error descriptivos.

4. **Memoria**: Se usa `DISPOSE()` para liberar la memoria de las referencias creadas con `NEW`.

5. **Tamaño de Strings**: Los strings tienen tamaños predefinidos:
   - BlobUrl: 512 caracteres
   - Response: 8192 caracteres
   - ParsedResult: 2048 caracteres
   - Ajustar según necesidad

6. **Servidor**: Por defecto apunta a `http://localhost:8085`. Modificar `BaseUrl` en `BuildBlobUrl` para otros servidores.

## Validaciones Recomendadas

```clarion
! Validar container
IF ~Container OR LEN(CLIP(Container)) = 0
  MESSAGE('Container no puede estar vacío', 'Error', ICON:Exclamation)
  RETURN
END

! Validar blobName
IF ~BlobName OR LEN(CLIP(BlobName)) = 0
  MESSAGE('BlobName no puede estar vacío', 'Error', ICON:Exclamation)
  RETURN
END

! Validar minutes (entre 1 minuto y 24 horas)
IF Minutes < 1 OR Minutes > 1440
  MESSAGE('Minutes debe ser entre 1 y 1440', 'Error', ICON:Exclamation)
  RETURN
END
```

## Compilación

Para compilar el ejemplo:

```bash
# Desde Visual Studio o línea de comandos de Clarion
CompileUploadUI.bat
```

O abrir el proyecto `UploadUI_C11.sln` en Visual Studio con Clarion 11.

## Pruebas

Para probar el endpoint:

1. Asegúrate de que el servidor esté corriendo en `http://localhost:8085`
2. Ejecuta `ReadBlobExample.exe` 
3. Verifica que el archivo blob exista en el contenedor especificado
4. La aplicación mostrará dos mensajes:
   - Respuesta JSON cruda del servidor
   - Datos formateados extraídos del JSON

## Archivos de Salida

- `blob_response.txt` - Contiene la respuesta JSON del servidor con la URL del blob y metadata

## Solución de Problemas

### Error: "No se generó archivo de respuesta"
- Verificar que el servidor esté corriendo
- Verificar conectividad de red
- Revisar permisos de escritura en el directorio

### Error: "Error en petición GET: Couldn't resolve host"
- Verificar que la URL del servidor sea correcta
- Verificar que el servidor esté accesible

### Error: "Respuesta vacía del servidor"
- El servidor respondió pero sin contenido
- Verificar que el blob exista en el contenedor
- Verificar logs del servidor

### URL mal codificada
- Usar siempre `BuildBlobUrl()` para construir la URL
- No codificar manualmente los parámetros
- `UrlEncode()` maneja todos los caracteres especiales automáticamente
