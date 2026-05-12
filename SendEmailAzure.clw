!---------------------------------------------------------------------------
! ENVÍO DE CORREOS ELECTRÓNICOS VÍA AZURE LOGIC APPS
! Este programa permite enviar correos electrónicos usando Azure Logic Apps
! con soporte para múltiples destinatarios y archivos adjuntos en base64
!---------------------------------------------------------------------------
!
! ⚠️ IMPORTANTE - SI OBTIENES ERROR 6 (COULDNT_RESOLVE_HOST):
!
! El Firewall de Windows bloquea conexiones salientes de libcurl por defecto.
!
! SOLUCIÓN: Ejecuta en PowerShell COMO ADMINISTRADOR:
!
!   New-NetFirewallRule -DisplayName "Clarion 11 - Desarrollo" `
!     -Direction Outbound -Program "C:\Clarion11\*" `
!     -Action Allow -Profile Any
!
! Esto crea una regla permanente que permite conexiones desde Clarion.
!
!---------------------------------------------------------------------------

  PRAGMA('project(#compile libcurl.clw)')
  PRAGMA('project(#pragma link(libcurl.lib))')
  PRAGMA('project(#compile jFiles.clw)')

  INCLUDE('libcurl.inc'),ONCE
  INCLUDE('StringTheory.inc'),ONCE
  INCLUDE('jFiles.inc'),ONCE

  MAP
    SendEmailAzure()
    ParseAzureEmailResponse(STRING pJsonResponse),STRING
    Base64EncodeFile(STRING pFilePath),STRING
    GetFileNameFromPath(STRING pFilePath),STRING
    GetMimeTypeFromExtension(STRING pFilePath),STRING
    ConvertTextToHtml(STRING pPlainText, <STRING pReplyToEmail>),STRING
    JsonEscape(STRING pText),STRING
  END

  CODE
  SendEmailAzure()
  RETURN

!---------------------------------------------------------------------------
SendEmailAzure                PROCEDURE()

curl                          TCurlHttpClass
res                           CURLcode
jsonBody                      STRING(1048576)  ! Buffer grande para el resultado final
respfile                      STRING(256)
response                      STRING(4096)

! ══════════════════════════════════════════════════════════════════
! CONFIGURAR ESTOS VALORES PARA TU ENVÍO DE CORREO
! ══════════════════════════════════════════════════════════════════
emailTo                       STRING(256)
emailCopy                     STRING(256)
emailReplyTo                  STRING(256)
emailSubject                  STRING(200)
emailMessage                  STRING(2048)
azureUrl                      STRING(1024)
! ══════════════════════════════════════════════════════════════════

! Queue para múltiples adjuntos
AttachmentQueue               QUEUE
FilePath                        STRING(256)
FileName                        STRING(100)
MimeType                        STRING(100)
                              END

i                             LONG

  CODE
  
  ! ════ CONFIGURACIÓN DE CORREO ════
  
  ! Destinatarios principales (separados por coma si son múltiples)
  emailTo = 'ivan@doxasistemas.com'
  
  ! Copias (separados por coma si son múltiples)
  emailCopy = 'ivan_dariob@hotmail.com'
  
  ! Email de respuesta (Reply-To) - dejar vacío para usar el remitente de la conexión
  emailReplyTo = 'soporte@doxasistemas.com'
  
  ! Asunto del correo
  emailSubject = 'Correo desde Clarion 11 - ' & FORMAT(TODAY(),@D10) & ' ' & FORMAT(CLOCK(),@T4)
  
  ! ════ OPCIÓN 1: Mensaje en HTML directo ════
  ! Si tienes HTML ya formateado, úsalo directamente:
  ! emailMessage = '<p><strong>Hola,</strong></p><p>Este es un mensaje con HTML</p>'
  
  ! ════ OPCIÓN 2: Convertir texto plano a HTML ════
  ! Si el usuario ingresa texto plano (con enters), conviértelo a HTML:
  emailMessage = ConvertTextToHtml('Hola,' & '<13,10>' & |
                                   '<13,10>' & |
                                   'Este es un correo de prueba desde Clarion 11.' & '<13,10>' & |
                                   'Fecha: ' & FORMAT(TODAY(),@D10) & '<13,10>' & |
                                   '<13,10>' & |
                                   'Características:' & '<13,10>' & |
                                   '- Múltiples destinatarios' & '<13,10>' & |
                                   '- Archivos adjuntos' & '<13,10>' & |
                                   '- Formato automático HTML' & '<13,10>' & |
                                   '<13,10>' & |
                                   'Saludos,' & '<13,10>' & |
                                   'El equipo de DoxaSistemas', emailReplyTo)
  
  ! ════ OPCIÓN 3: Desde una variable de texto (entrada del usuario) ════
  ! Si el texto viene de una caja de texto:
  ! emailMessage = ConvertTextToHtml(TextoDelUsuario)
  
  ! ════ AGREGAR ARCHIVOS ADJUNTOS (múltiples) ════
  ! Dejar el queue vacío si no se requieren adjuntos
  
  ! Ejemplo: Adjuntar varios archivos
  ! CLEAR(AttachmentQueue)
  ! AttachmentQueue.FilePath = 'C:\temp\documento1.pdf'
  ! AttachmentQueue.FileName = ''  ! Dejar vacío para auto-detectar
  ! AttachmentQueue.MimeType = ''  ! Dejar vacío para auto-detectar
  ! ADD(AttachmentQueue)
  ! 
  ! AttachmentQueue.FilePath = 'C:\temp\imagen.jpg'
  ! AttachmentQueue.FileName = ''
  ! AttachmentQueue.MimeType = ''
  ! ADD(AttachmentQueue)
  
  ! Por ahora, queue vacío = sin adjuntos
  FREE(AttachmentQueue)
  
  ! URL de Azure Logic Apps
  azureUrl = 'https://prod-16.northcentralus.logic.azure.com:443/workflows/f813afc0ca4b44fda7fb896f16241524/triggers/When_a_HTTP_request_is_received/paths/invoke?api-version=2016-10-01&sp=%2Ftriggers%2FWhen_a_HTTP_request_is_received%2Frun&sv=1.0&sig=eor765_bm2JVL_5tAwdq50Q4_IQZxJWsQOiDX5BhzzM'
  
  ! ════════════════════════════════════════════════════════════════
  
  MESSAGE('═══ ENVÍO DE CORREO ELECTRÓNICO ═══<13,10><13,10>' & |
          'Para: ' & CLIP(emailTo) & '<13,10>' & |
          'Copia: ' & CLIP(emailCopy) & '<13,10>' & |
          CHOOSE(CLIP(emailReplyTo) <> '', 'Responder a: ' & CLIP(emailReplyTo) & '<13,10>', '') & |
          'Asunto: ' & CLIP(emailSubject) & '<13,10><13,10>' & |
          'Presiona OK para enviar...', |
          'Azure Email Service', ICON:Mail)
  
  ! Inicializar libcurl
  curl.Init()
  
  ! Configurar SSL
  curl.SetSSLVerifyHost(FALSE)
  curl.SetSSLVerifyPeer(FALSE)
  curl.SetSSLVersion(CURL_SSLVERSION_DEFAULT)
  
  ! ════ CONSTRUIR JSON MANUALMENTE ════
  ! Nota: <123> = {, <125> = }, <91> = [, <93> = ]
  
  jsonBody = '<123><13,10>'
  jsonBody = CLIP(jsonBody) & '  "email": ["' & JsonEscape(CLIP(emailTo)) & '"],<13,10>'
  jsonBody = CLIP(jsonBody) & '  "copy": ["' & JsonEscape(CLIP(emailCopy)) & '"],<13,10>'
  
  ! Agregar ReplyTo si está especificado
  IF CLIP(emailReplyTo) <> ''
    jsonBody = CLIP(jsonBody) & '  "replyTo": "' & JsonEscape(CLIP(emailReplyTo)) & '",<13,10>'
  END
  
  ! Agregar asunto y mensaje (escapar caracteres especiales)
  jsonBody = CLIP(jsonBody) & '  "subject": "' & JsonEscape(CLIP(emailSubject)) & '",<13,10>'
  jsonBody = CLIP(jsonBody) & '  "message": "' & JsonEscape(CLIP(emailMessage)) & '"'
  
  ! ════ AGREGAR ADJUNTOS (si existen en la queue) ════
  IF RECORDS(AttachmentQueue) > 0
    jsonBody = CLIP(jsonBody) & ',<13,10>  "attachments": <91><13,10>'
    
    i = 0
    LOOP
      i += 1
      GET(AttachmentQueue, i)
      IF ERRORCODE() THEN BREAK.
      
      ! Verificar que el archivo exista
      IF ~EXISTS(AttachmentQueue.FilePath)
        MESSAGE('Advertencia: No existe el archivo ' & CLIP(AttachmentQueue.FilePath), |
                'Archivo no encontrado', ICON:Exclamation)
        CYCLE
      END
      
      ! Auto-detectar nombre si está vacío
      IF CLIP(AttachmentQueue.FileName) = ''
        AttachmentQueue.FileName = GetFileNameFromPath(AttachmentQueue.FilePath)
      END
      
      ! Auto-detectar tipo MIME si está vacío
      IF CLIP(AttachmentQueue.MimeType) = ''
        AttachmentQueue.MimeType = GetMimeTypeFromExtension(AttachmentQueue.FilePath)
      END
      
      ! Agregar coma si no es el primer adjunto
      IF i > 1
        jsonBody = CLIP(jsonBody) & ',<13,10>'
      END
      
      ! Crear objeto de adjunto
      jsonBody = CLIP(jsonBody) & '    <123><13,10>'
      jsonBody = CLIP(jsonBody) & '      "name": "' & JsonEscape(CLIP(AttachmentQueue.FileName)) & '",<13,10>'
      jsonBody = CLIP(jsonBody) & '      "contentType": "' & JsonEscape(CLIP(AttachmentQueue.MimeType)) & '",<13,10>'
      jsonBody = CLIP(jsonBody) & '      "ContentBytes": "' & CLIP(Base64EncodeFile(AttachmentQueue.FilePath)) & '"<13,10>'
      jsonBody = CLIP(jsonBody) & '    <125>'
    END
    
    jsonBody = CLIP(jsonBody) & '<13,10>  <93>'
  END
  
  jsonBody = CLIP(jsonBody) & '<13,10><125>'
  
  ! Mostrar JSON (para depuración - comentar en producción)
  !MESSAGE('JSON:<13,10><13,10>' & CLIP(jsonBody), 'JSON Request', ICON:Asterisk)
  
  ! ════ CONFIGURAR MÉTODO POST ════
  curl.SetCustomRequest('POST')
  
  ! ════ CONFIGURAR HEADERS PARA JSON ════
  curl.FreeHttpHeaders()
  curl.AddHttpHeader('Content-Type: application/json; charset=utf-8')
  curl.AddHttpHeader('Content-Length: '& LEN(CLIP(jsonBody)))
  curl.SetHttpHeaders()
  
  ! ════ EJECUTAR POST CON SENDREQUEST ════
  respfile = 'email_azure_response.json'
  res = curl.SendRequest(CLIP(azureUrl), jsonBody, respfile)
  
  ! ════ EVALUAR RESULTADO ════
  IF res = CURLE_OK
    ! Leer respuesta
    response = ReadResponseFile(respfile)
    
    ! Parsear y mostrar respuesta estructurada
    MESSAGE(ParseAzureEmailResponse(response), 'Envío Exitoso', ICON:Asterisk)
  ELSIF res = -1
    MESSAGE('❌ ERROR<13,10><13,10>' & |
            'No se pudo crear el archivo de respuesta.' & '<13,10><13,10>' & |
            'Verifica permisos de escritura en el directorio.', |
            'Error', ICON:Exclamation)
  ELSIF res = 6  ! CURLE_COULDNT_RESOLVE_HOST
    MESSAGE('❌ ERROR 6: NO SE PUDO RESOLVER EL HOST<13,10><13,10>' & |
            'Error: ' & curl.StrError(res) & '<13,10><13,10>' & |
            '⚠️ CAUSA: El Firewall de Windows está bloqueando libcurl<13,10><13,10>' & |
            '✅ SOLUCIÓN PERMANENTE:<13,10>' & |
            'Ejecuta en PowerShell COMO ADMINISTRADOR:<13,10><13,10>' & |
            'New-NetFirewallRule -DisplayName "Clarion 11" `<13,10>' & |
            '  -Direction Outbound -Program "C:\Clarion11\*" `<13,10>' & |
            '  -Action Allow -Profile Any<13,10><13,10>' & |
            'Esto crea una regla permanente que permite<13,10>' & |
            'conexiones desde todos los programas Clarion.<13,10><13,10>' & |
            '📄 Ver archivo: FIREWALL_SOLUTION.md para más detalles', |
            'Error de Firewall', ICON:Exclamation)
  ELSE
    MESSAGE('❌ ERROR EN LA COMUNICACIÓN<13,10><13,10>' & |
            'Código de Error: ' & res & '<13,10>' & |
            'Error libcurl: ' & curl.StrError(res) & '<13,10><13,10>' & |
            'Posibles causas:<13,10>' & |
            '- La URL de Azure Logic Apps no es válida<13,10>' & |
            '- Hay un problema de red/firewall<13,10>' & |
            '- El servicio de Azure está inactivo<13,10>' & |
            '- Problemas de SSL/certificados', |
            'Error', ICON:Exclamation)
  END
  
  curl.Cleanup()
  
  RETURN


!---------------------------------------------------------------------------
ReadResponseFile              PROCEDURE(STRING pFileName)
!Lee el contenido de un archivo de respuesta usando StringTheory

st                            StringTheory
Result                        STRING(32000)

  CODE
  Result = ''
  
  ! Verificar que el archivo exista
  IF ~EXISTS(pFileName)
    MESSAGE('No se generó archivo de respuesta', 'Error', ICON:Exclamation)
    RETURN Result
  END
  
  ! Cargar archivo usando StringTheory
  st.SetValue('')
  st.LoadFile(CLIP(pFileName))
  Result = CLIP(st.GetValue())
  
  ! Verificar que la respuesta no esté vacía
  IF LEN(Result) = 0
    MESSAGE('Respuesta vacía del servidor (' & CLIP(pFileName) & ')', |
            'Advertencia', ICON:Exclamation)
  END
  
  RETURN Result


!---------------------------------------------------------------------------
GetFileNameFromPath           PROCEDURE(STRING pFilePath)
!Extrae el nombre del archivo (con extensión) desde una ruta completa
!Ejemplos: 
!  'C:\temp\documento.pdf' -> 'documento.pdf'
!  'C:\carpeta\archivo sin espacios.txt' -> 'archivo sin espacios.txt'

st                            StringTheory
Result                        STRING(256)

  CODE
  ! Usar StringTheory para extraer el nombre del archivo (con extensión)
  Result = st.FileNameOnly(pFilePath)
  
  RETURN CLIP(Result)


!---------------------------------------------------------------------------
GetMimeTypeFromExtension      PROCEDURE(STRING pFilePath)
!Determina el tipo MIME basado en la extensión del archivo
!Soporta los tipos más comunes

st                            StringTheory
Result                        STRING(100)
Ext                           STRING(10)

  CODE
  Result = 'application/octet-stream'  ! Tipo por defecto
  
  ! Extraer extensión usando StringTheory (sin punto, directamente)
  Ext = UPPER(st.ExtensionOnly(pFilePath))
  
  ! Determinar tipo MIME según extensión
  CASE CLIP(Ext)
    OF 'PDF'
      Result = 'application/pdf'
    OF 'DOC'
      Result = 'application/msword'
    OF 'DOCX'
      Result = 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
    OF 'XLS'
      Result = 'application/vnd.ms-excel'
    OF 'XLSX'
      Result = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
    OF 'PPT'
      Result = 'application/vnd.ms-powerpoint'
    OF 'PPTX'
      Result = 'application/vnd.openxmlformats-officedocument.presentationml.presentation'
    OF 'TXT'
      Result = 'text/plain'
    OF 'CSV'
      Result = 'text/csv'
    OF 'HTML' OROF 'HTM'
      Result = 'text/html'
    OF 'XML'
      Result = 'text/xml'
    OF 'JSON'
      Result = 'application/json'
    OF 'ZIP'
      Result = 'application/zip'
    OF 'RAR'
      Result = 'application/x-rar-compressed'
    OF 'JPG' OROF 'JPEG'
      Result = 'image/jpeg'
    OF 'PNG'
      Result = 'image/png'
    OF 'GIF'
      Result = 'image/gif'
    OF 'BMP'
      Result = 'image/bmp'
    OF 'TIFF' OROF 'TIF'
      Result = 'image/tiff'
    OF 'MP3'
      Result = 'audio/mpeg'
    OF 'WAV'
      Result = 'audio/wav'
    OF 'MP4'
      Result = 'video/mp4'
    OF 'AVI'
      Result = 'video/x-msvideo'
    END
  
  RETURN CLIP(Result)


!---------------------------------------------------------------------------
ParseAzureEmailResponse       PROCEDURE(STRING pJsonResponse)
!Parsea la respuesta JSON de Azure y retorna un mensaje formateado usando jFiles

json                          JSONClass
str                           &STRING
code                          STRING(10)
message                       STRING(256)
status                        STRING(50)
timestamp                     STRING(50)
result                        STRING(2048)

  CODE
  ! Crear referencia para parsear JSON con jFiles
  str &= NEW STRING(SIZE(pJsonResponse))
  str = pJsonResponse
  
  ! Iniciar parser JSON
  json.Start()
  json.SetTagCase(jf:CaseAsIs)
  json.LoadString(str)
  
  ! Extraer valores del JSON usando jFiles (más robusto)
  code = json.GetValueByName('code')
  message = json.GetValueByName('message')
  status = json.GetValueByName('status')
  timestamp = json.GetValueByName('timestamp')
  
  ! Limpiar memoria
  DISPOSE(str)
  
  ! Construir mensaje formateado
  result = '✅ CORREO ENVIADO EXITOSAMENTE!<13,10><13,10>' & |
           '═══ RESPUESTA DE AZURE ═══<13,10><13,10>' & |
           'Código: ' & CLIP(code) & '<13,10>' & |
           'Mensaje: ' & CLIP(message) & '<13,10>' & |
           'Estado: ' & CLIP(status) & '<13,10>' & |
           'Timestamp: ' & CLIP(timestamp) & '<13,10><13,10>' & |
           '═══ JSON COMPLETO ═══<13,10>' & |
           CLIP(pJsonResponse)
  
  RETURN CLIP(Result)


!---------------------------------------------------------------------------
ConvertTextToHtml             PROCEDURE(STRING pPlainText, <STRING pReplyToEmail>)
!Convierte texto plano a HTML, manejando saltos de línea y caracteres especiales
!Los enters se convierten en <br> o <p> según el contexto
!Limpia caracteres no permitidos y escapa caracteres especiales HTML
!Optimizado usando métodos nativos de StringTheory
!Si se proporciona pReplyToEmail, agrega bloque HTML de "Responde a"

st                            StringTheory
cleaned                       StringTheory
Result                        STRING(8192)
i                             LONG
c                             STRING(1)
CharCode                      LONG

  CODE
  Result = ''
  
  ! Si el texto está vacío, retornar vacío
  IF CLIP(pPlainText) = ''
    RETURN ''
  END
  
  ! ════ LIMPIAR CARACTERES NO PERMITIDOS EN HTML ════
  ! Remover caracteres de control no válidos (excepto tab, LF, CR)
  ! Usar StringTheory para construir string limpio
  st.SetValue(pPlainText)
  cleaned.Free()
  
  ! Recorrer cada caracter y copiar solo los válidos
  LOOP i = 1 TO st.Length()
    c = st.Slice(i, i)  ! Obtener carácter en posición i (inicio=i, fin=i)
    CharCode = VAL(c)   ! Obtener código del carácter una sola vez
    
    ! Permitir: tab (9), LF (10), CR (13), espacio y superiores (32+)
    IF CharCode = 9 OR CharCode = 10 OR CharCode = 13 OR CharCode >= 32
      cleaned.Append(c)
    END
    ! Los demás caracteres de control (0-8, 11-12, 14-31) se ignoran
  END
  
  ! ════ ESCAPAR CARACTERES ESPECIALES HTML ════
  ! IMPORTANTE: El ampersand (&) debe ser el primero para evitar doble escape
  cleaned.Replace('&', '&amp;')     ! Ampersand primero (muy importante el orden)
  cleaned.Replace('<', '&lt;')      ! Menor que
  cleaned.Replace('>', '&gt;')      ! Mayor que
  cleaned.Replace('"', '&quot;')    ! Comillas dobles
  cleaned.Replace('''', '&#39;')    ! Comilla simple/apóstrofe
  
  ! ════ CONVERTIR SALTOS DE LÍNEA A HTML ════
  ! Dos saltos seguidos (línea en blanco) se convierten en </p><p>
  cleaned.Replace('<13,10><13,10>', '</p><p>')  ! Doble CRLF (Windows)
  cleaned.Replace('<10><10>', '</p><p>')        ! Doble LF (Unix)
  cleaned.Replace('<13,10>', '<br>')            ! CRLF simple (Windows)
  cleaned.Replace('<10>', '<br>')               ! LF simple (Unix)
  cleaned.Replace('<13>', '<br>')               ! CR simple (Mac antiguo)
  
  ! ════ AGREGAR BLOQUE DE "RESPONDE A" SI ESTÁ ESPECIFICADO ════
  IF OMITTED(pReplyToEmail) = FALSE AND CLIP(pReplyToEmail) <> ''
    cleaned.Append('<br>')
    cleaned.Append('<p>')
    cleaned.Append('<strong>Responde a: </strong>')
    cleaned.Append(CLIP(pReplyToEmail))
    cleaned.Append('</p>')
  END
  
  ! Envolver todo en párrafos
  st.Free()
  st.SetValue('<p>')
  st.Append(cleaned.GetValue())
  st.Append('</p>')
  
  Result = st.GetValue()
  
  RETURN CLIP(Result)


!---------------------------------------------------------------------------
Base64EncodeFile              PROCEDURE(STRING pFilePath)
!Codifica un archivo en Base64 usando StringTheory
!Implementación optimizada y confiable

st                            StringTheory
Result                        STRING(1048576)

  CODE
  Result = ''
  
  ! Verificar que el archivo exista
  IF ~EXISTS(pFilePath)
    MESSAGE('No existe el archivo adjunto (' & CLIP(pFilePath) & ').', ||
            'Error', ICON:Exclamation)
    RETURN Result
  END
  
  ! Usar StringTheory para cargar y codificar
  st.SetValue('')
  st.LoadFile(CLIP(pFilePath))
  st.Base64Encode(st:noWrap)
  Result = st.GetValue()
  
  RETURN Result


!---------------------------------------------------------------------------
JsonEscape                    PROCEDURE(STRING pText)
!Escapa caracteres especiales para JSON (comillas, backslash, saltos de línea, etc.)
!También escapa caracteres Unicode (tildes, ñ, etc.) como \uXXXX
!IMPORTANTE: st.JSONEncode() NO funciona correctamente con Azure Logic Apps
!Por eso usamos implementación manual para garantizar compatibilidad

st                            StringTheory
stHex                         StringTheory
Result                        STRING(65000)
escaped                       STRING(65000)
i                             LONG
c                             STRING(1)
CharCode                      LONG

  CODE
  Result = ''
  escaped = ''
  
  IF ~pText OR LEN(CLIP(pText)) = 0
    RETURN Result
  END
  
  ! Primero hacer reemplazos básicos con StringTheory
  st.SetValue(pText)
  
  ! Escapar caracteres especiales en orden correcto
  st.Replace('\', '\\')      ! Backslash PRIMERO - reemplazar TODAS las ocurrencias
  st.Replace('"', '\"')      ! Comillas dobles - reemplazar TODAS las ocurrencias
  
  ! IMPORTANTE: Convertir TODOS los saltos de línea a \n (no \r\n)
  ! Azure Logic Apps rechaza \r\n en JSON
  st.Replace('<13,10>', '\n')  ! CRLF -> \n - reemplazar TODAS las ocurrencias
  st.Replace('<10>', '\n')     ! LF -> \n - reemplazar TODAS las ocurrencias
  st.Replace('<13>', '\n')     ! CR -> \n - reemplazar TODAS las ocurrencias
  st.Replace('<9>', '\t')      ! Tab - reemplazar TODAS las ocurrencias
  
  ! Ahora escapar TODOS los caracteres Unicode (> 127) como \uXXXX
  ! Esto asegura compatibilidad total con Azure
  LOOP i = 1 TO st.Length()
    c = st.Slice(i, i)
    CharCode = VAL(c)
    
    IF CharCode > 127
      ! Convertir a formato \uXXXX hexadecimal usando StringTheory
      stHex.SetValue(CharCode)
      stHex.Radix(16, -4, '0')  ! Convertir a hexadecimal con 4 dígitos rellenos con ceros
      escaped = CLIP(escaped) & '\u' & LOWER(stHex.GetValue())
    ELSE
      ! Carácter ASCII válido, agregar tal cual
      escaped = CLIP(escaped) & c
    END
  END
  
  Result = escaped
  
  RETURN CLIP(Result)



