# Visualizar Imágenes desde URLs HTTPS en Clarion 11

Este directorio contiene ejemplos de cómo visualizar imágenes alojadas en URLs HTTPS dentro de aplicaciones Clarion 11.

## 📁 Archivos de Ejemplo

### 1. **ViewImageFromURL.clw** - Usando libcurl + Control IMAGE ✅ Recomendado
- **Ventajas:**
  - Mayor control sobre la descarga
  - Funciona con cualquier tipo de imagen (JPG, PNG, GIF, BMP)
  - Manejo de errores detallado
  - Compatible con tus procedimientos existentes de libcurl
  - La imagen se almacena localmente (puedes guardarla permanentemente si lo necesitas)
  
- **Desventajas:**
  - Requiere descargar la imagen primero (ocupa espacio temporal)
  - Necesitas tener libcurl configurado

- **Cómo usar:**
  ```clarion
  ! Opción A: Ejecutar el programa completo
  ! Compilar ViewImageFromURL.clw como programa independiente
  
  ! Opción B: Copiar la función a tu código
  success = DownloadAndShowImage('https://ejemplo.com/imagen.jpg')
  IF success
    ?MiControlImagen{PROP:Text} = GLO:TempImageFile
  END
  ```

### 2. **ViewImageBrowser.clw** - Usando Web Browser Control
- **Ventajas:**
  - No requiere descargar el archivo
  - Muestra la imagen directamente desde la URL
  - No requiere libcurl
  - Más rápido para visualización temporal
  
- **Desventajas:**
  - Depende del control ActiveX de Internet Explorer
  - Menos control sobre errores de red
  - Puede mostrar interfaz de navegador (botones, etc.)

- **Cómo usar:**
  ```clarion
  ! En tu ventana, agrega:
  OLE,AT(10,10,580,450),USE(?WebBrowser),CREATE('Shell.Explorer.2')
  
  ! Luego en el código:
  ?WebBrowser{PROP:DoVerb, 1} = 0
  ?WebBrowser{PROP:DoMethod, 'Navigate', 'https://ejemplo.com/imagen.jpg'}
  ```

## 🚀 Compilación

### Para ViewImageFromURL.clw:
```batch
# Requiere que tengas configurado libcurl
# Ya tienes las referencias en tu proyecto actual:
PRAGMA('project(#compile libcurl.clw)')
PRAGMA('project(#pragma link(libcurl.lib))')
```

### Para ViewImageBrowser.clw:
```batch
# No requiere dependencias adicionales
# Solo necesita el control OLE de Windows (Shell.Explorer.2)
```

## 📋 Integración en tu Proyecto Actual

Si quieres agregar esta funcionalidad a **UploadUI.clw**, puedes:

### Opción 1: Botón de "Vista Previa" antes de subir

```clarion
! En la ventana MainWindow, agregar:
BUTTON('Vista Previa'),AT(x,y,90,25),USE(?BtnPreview)

! En el ACCEPT:
OF ?BtnPreview
  IF FileName AND EXISTS(FileName)
    ! Mostrar imagen local en un control IMAGE
    ?ImageControl{PROP:Text} = CLIP(FileName)
  END
```

### Opción 2: Ver imagen subida desde el Blob Storage

```clarion
! Después de subir exitosamente, obtener la URL del blob y mostrarla
blobURL STRING(512)

! Parsear la respuesta JSON para obtener la URL
blobURL = ParseBlobResponse(response)

! Mostrar la imagen
IF DownloadAndShowImage(blobURL)
  ! La imagen se abre en ventana o control
END
```

## 🔧 Configuración SSL

Ambos métodos funcionan con HTTPS. Para ViewImageFromURL.clw:

```clarion
! Opción 1: Sin verificación SSL (útil para desarrollo)
sslpeer = 0
curl.SetSSLVerifyPeer(sslpeer)

! Opción 2: Con verificación SSL (producción)
sslpeer = 1
curl.SetSSLVerifyPeer(sslpeer)
curl.SetOpt(CURLOPT_CAINFO, 'C:\ruta\a\cacert.pem')  ! Certificados CA
```

## 💡 Ejemplos de URLs para Probar

```clarion
! URL de prueba con placeholder
'https://via.placeholder.com/600x400/0000FF/FFFFFF?text=Prueba+Clarion'

! URL de una imagen real (ejemplo)
'https://upload.wikimedia.org/wikipedia/commons/thumb/3/3a/Cat03.jpg/300px-Cat03.jpg'

! Tu servidor Blob Storage
'https://tustorage.blob.core.windows.net/desarrollo/CE/2026/documento.jpg'
```

## 📝 Notas Importantes

1. **Formatos soportados**: JPG, JPEG, PNG, GIF, BMP
2. **Timeout**: ViewImageFromURL.clw tiene timeout de 60 segundos para la descarga
3. **Archivo temporal**: Se crea en `LONGPATH()` (directorio TEMP de Windows)
4. **Limpieza**: El archivo temporal se elimina al cerrar la ventana
5. **Tamaño**: Para imágenes muy grandes, considera mostrar un mensaje de "Cargando..."

## 🎯 Recomendación Final

**Usa ViewImageFromURL.clw (libcurl + IMAGE)** si:
- Ya tienes libcurl en tu proyecto ✓
- Necesitas control preciso sobre errores
- Quieres guardar la imagen localmente también
- Trabajas con diferentes formatos de imagen

**Usa ViewImageBrowser.clw (Web Browser)** si:
- Solo necesitas visualización rápida
- No quieres agregar dependencias
- La imagen es temporal y no necesitas guardarla

## 🔗 Relacionado

- [Upload.clw](Upload.clw) - Upload mediante consola
- [UploadUI.clw](UploadUI.clw) - Upload con interfaz gráfica
- [README.md](README.md) - Documentación principal del proyecto
