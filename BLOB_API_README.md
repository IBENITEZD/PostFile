# Consumo de API blob/read-url con libcurl en Clarion

## Descripción

Este documento explica cómo consumir el endpoint `blob/read-url` usando libcurl en Clarion.

## Comando curl Original

```bash
curl --location 'http://localhost:8085/blob/read-url?container=desarrollo&blobName=2026%2FORD%2F2026-02-24T20-29-20-455Z_Comprobante_Pago.pdf&minutes=15' \
--header 'Content-Type: application/json'
```

## Implementación en Clarion

### Archivos Creados/Modificados

1. **ReadBlobExample.clw** - Ejemplo standalone completo
2. **UploadUI.clw** - Se agregó procedimiento `ReadBlobUrl()` a la aplicación existente

### Uso del Procedimiento ReadBlobUrl

```clarion
! Declarar la URL con parámetros
BlobUrl STRING(512)
Response STRING(8192)

! URL del endpoint (los caracteres especiales están codificados)
BlobUrl = 'http://localhost:8085/blob/read-url?container=desarrollo&blobName=2026%2FORD%2F2026-02-24T20-29-20-455Z_Comprobante_Pago.pdf&minutes=15'

! Realizar la petición GET
Response = ReadBlobUrl(BlobUrl)

! Mostrar o procesar la respuesta
MESSAGE(CLIP(Response), 'Respuesta', ICON:Asterisk)
```

### Detalles Técnicos de la Implementación

El procedimiento `ReadBlobUrl` realiza los siguientes pasos:

1. **Inicialización**: Crea y inicializa el objeto `TCurlHttpClass`
   ```clarion
   curl.Init()
   ```

2. **Configuración de Headers**: Agrega el header `Content-Type: application/json`
   ```clarion
   headers &= NEW CurlSList
   headers.Append('Content-Type: application/json')
   ```

3. **Configuración de Opciones CURL**:
   - `CURLOPT_URL`: URL del endpoint
   - `CURLOPT_FOLLOWLOCATION`: Habilita el seguimiento de redirecciones (equivalente a `--location`)
   - `CURLOPT_HTTPHEADER`: Headers personalizados
   - `CURLOPT_WRITEDATA`: Archivo donde se guardará la respuesta
   
   ```clarion
   curl.SetOpt(CURLOPT_URL, CLIP(pBlobUrl))
   curl.SetOpt(CURLOPT_FOLLOWLOCATION, 1)
   curl.SetOpt(CURLOPT_HTTPHEADER, headers)
   curl.SetOpt(CURLOPT_WRITEDATA, respfile)
   ```

4. **Ejecución**: Realiza la petición GET
   ```clarion
   res = curl.EasyPerform()
   ```

5. **Manejo de Respuesta**: Lee el archivo de respuesta y devuelve el contenido
   ```clarion
   IF res = CURLE_OK
     ResponseText = ReadResponseFile(respfile)
   ELSE
     ResponseText = 'Error en petición GET: ' & curl.StrError(res)
   END
   ```

6. **Limpieza**: Libera recursos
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

### Notas Importantes

1. **Codificación de URL**: Los caracteres especiales en la URL deben estar codificados:
   - `/` = `%2F`
   - `-` = `%2D`
   - `:` = `%3A`
   
2. **Respuesta**: La respuesta del servidor se guarda en el archivo `blob_response.txt` y luego se lee en memoria.

3. **Manejo de Errores**: El procedimiento verifica el código de retorno `CURLcode` y devuelve mensajes de error descriptivos.

4. **Memoria**: Se usa `DISPOSE(headers)` para liberar la memoria de la lista de headers.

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
2. Ejecuta `ReadBlobExample.exe` o usa el botón en la interfaz de `UploadUI`
3. Verifica que el archivo blob exista en el contenedor especificado

## Archivos de Salida

- `blob_response.txt` - Contiene la respuesta JSON del servidor con la URL del blob

