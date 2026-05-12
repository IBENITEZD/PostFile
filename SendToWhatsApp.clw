  PROGRAM

  PRAGMA('project(#compile libcurl.clw)')
  PRAGMA('project(#pragma link(libcurl.lib))')
  PRAGMA('project(#compile jFiles.clw)')

  INCLUDE('libcurl.inc'),ONCE
  INCLUDE('jFiles.inc'),ONCE

  MAP
    MainWindow()
    DoUploadAndSend(), BYTE
    SendToWhatsAppOwnService(STRING pFileUrl, STRING pPhone, STRING pCaption, STRING pFileName), BYTE
    UploadToBlobStorage(STRING pFilePath, STRING pContainer, STRING pPath, STRING pIdTrans, STRING pNumDoc), STRING
    ParseBlobResponse(STRING pJsonResponse), STRING
    GetBlobReadUrl(STRING pJsonResponse), STRING
    ReadResponseFile(STRING pFileName), STRING
    GetMimeType(STRING pFileName), STRING
    UrlEncode(STRING pText), STRING
  END

GLO:FileName                  CSTRING(256)
GLO:IdTransaccion             CSTRING(33)
GLO:NumDocumento              CSTRING(33)
GLO:PhoneNumber               CSTRING(20)
GLO:WhatsAppMessage           STRING(500)
GLO:ServerURL                 CSTRING(256)
GLO:WhatsAppServiceURL        CSTRING(256)
GLO:StatusMsg                 STRING(4096)

  CODE
  MainWindow()
  RETURN

!---------------------------------------------------------------------------
MainWindow                    PROCEDURE()

FileName                      CSTRING(256)
IdTransaccion                 CSTRING(33)
NumDocumento                  CSTRING(33)
PhoneNumber                   CSTRING(20)
WhatsAppMessage               STRING(500)
ServerURL                     CSTRING(256)
WhatsAppServiceURL            CSTRING(256)
StatusMsg                     STRING(4096)

Window                        WINDOW('Enviar Archivos a WhatsApp vía Azure Blob'),AT(,,700,600),CENTER,|
                                GRAY,SYSTEM,MAX,RESIZE
                                PANEL,AT(5,5,690,195),USE(?PanelUpload),BEVEL(-1)
                                  PROMPT('═══ 1. ARCHIVO A ENVIAR ═══'),AT(15,10),USE(?Label1),FONT(,10,,FONT:bold)
                                  PROMPT('Archivo:'),AT(15,30),USE(?PromptFile)
                                  ENTRY(@s255),AT(80,30,500,13),USE(FileName),REQ
                                  BUTTON('...'),AT(585,30,95,25),USE(?BtnBrowse)
                                  PROMPT('ID Transacción:'),AT(15,55),USE(?PromptTrans)
                                  ENTRY(@s32),AT(120,55,150,13),USE(IdTransaccion),REQ
                                  PROMPT('Núm. Documento:'),AT(290,55),USE(?PromptDoc)
                                  ENTRY(@s32),AT(400,55,150,13),USE(NumDocumento),REQ
                                  PROMPT('Servidor Blob:'),AT(15,80),USE(?PromptURL)
                                  ENTRY(@s255),AT(120,80,560,13),USE(ServerURL),REQ
                                  PROMPT('═══ 2. DESTINO WHATSAPP ═══'),AT(15,105),USE(?Label2),FONT(,10,,FONT:bold)
                                  PROMPT('Teléfono (con código país):'),AT(15,125),USE(?PromptPhone),|
                                    TIP('Formato: +57XXXXXXXXXX (incluir +)')
                                  ENTRY(@s19),AT(180,125,200,13),USE(PhoneNumber),REQ,|
                                    TIP('Ejemplo: +573001234567')
                                  PROMPT('Mensaje:'),AT(15,148),USE(?PromptMessage)
                                  TEXT,AT(80,148,600,40),USE(WhatsAppMessage),VSCROLL,REQ
                                PANEL,AT(5,205,690,50),USE(?PanelService),BEVEL(-1)
                                  PROMPT('═══ 3. SERVICIO WHATSAPP ═══'),AT(15,210),USE(?Label3),FONT(,10,,FONT:bold)
                                  PROMPT('URL Servicio:'),AT(15,230),USE(?PromptServiceURL)
                                  ENTRY(@s255),AT(110,230,570,13),USE(WhatsAppServiceURL),REQ
                                PANEL,AT(5,260,690,30),USE(?PanelButton),BEVEL(-1)
                                  BUTTON('📤 SUBIR A BLOB Y ENVIAR A WHATSAPP'),AT(200,265,300,20),|
                                    USE(?BtnSend),FONT(,10,,FONT:bold),DEFAULT,|
                                    TIP('1. Sube archivo a Azure Blob Storage<13,10>2. Envía link por WhatsApp')
                                PANEL,AT(5,295,690,260),USE(?PanelStatus),BEVEL(-1),VSCROLL
                                  TEXT,AT(10,300,675,250),USE(StatusMsg),VSCROLL,READONLY,FONT('Consolas',9)
                                PANEL,AT(5,560,690,35),USE(?PanelControl),BEVEL(-1)
                                  BUTTON('Limpiar'),AT(250,567,80,25),USE(?BtnClear)
                                  BUTTON('Salir'),AT(360,567,80,25),USE(?BtnClose)
                              END

  CODE
  ! Valores por defecto
  ServerURL = 'http://localhost:8085/upload?container=desarrollo&path=CE/2026'
  IdTransaccion = 'LAB'
  NumDocumento = '0100058495'
  FileName = 'C:\Aenviar\REPORTE.PDF'
  PhoneNumber = '+573116800819'
  WhatsAppMessage = 'Estimado cliente, adjunto su factura. Gracias por su preferencia.'
  
  ! URL del servicio WhatsApp propio
  WhatsAppServiceURL = 'http://localhost:8085/whatsapp/send-file'
  
  StatusMsg = '✓ Listo para enviar archivo<13,10><13,10>'
  StatusMsg = CLIP(StatusMsg) & '📋 PROCESO:<13,10>'
  StatusMsg = CLIP(StatusMsg) & '1. Seleccionar archivo PDF/Excel/Imagen/etc<13,10>'
  StatusMsg = CLIP(StatusMsg) & '2. Ingresar número WhatsApp (con código país +)<13,10>'
  StatusMsg = CLIP(StatusMsg) & '3. Verificar URL del servicio WhatsApp<13,10>'
  StatusMsg = CLIP(StatusMsg) & '4. Presionar botón para enviar<13,10><13,10>'
  StatusMsg = CLIP(StatusMsg) & '⚠️ NOTA: El archivo se subirá primero a Azure Blob Storage,<13,10>'
  StatusMsg = CLIP(StatusMsg) & '   luego se enviará el link por WhatsApp usando tu servicio propio'
  
  OPEN(Window)
  
  ACCEPT
    CASE ACCEPTED()
    OF ?BtnBrowse
      FileName = FILEDIALOG('Seleccionar archivo',FileName,|
                 'PDF|*.PDF|Excel|*.XLS;*.XLSX|Word|*.DOC;*.DOCX|Imágenes|*.JPG;*.JPEG;*.PNG;*.GIF;*.BMP|Todos|*.*',|
                 FILE:LongName)
      DISPLAY()
      
    OF ?BtnSend
      ! Validaciones
      IF ~FileName
        MESSAGE('Debe seleccionar un archivo','Error',ICON:Exclamation)
        CYCLE
      END
      IF ~EXISTS(FileName)
        MESSAGE('El archivo no existe: ' & CLIP(FileName),'Error',ICON:Exclamation)
        CYCLE
      END
      IF ~IdTransaccion
        MESSAGE('Debe ingresar ID de Transacción','Error',ICON:Exclamation)
        SELECT(?IdTransaccion)
        CYCLE
      END
      IF ~NumDocumento
        MESSAGE('Debe ingresar Número de Documento','Error',ICON:Exclamation)
        SELECT(?NumDocumento)
        CYCLE
      END
      IF ~PhoneNumber
        MESSAGE('Debe ingresar número de WhatsApp','Error',ICON:Exclamation)
        SELECT(?PhoneNumber)
        CYCLE
      END
      IF SUB(CLIP(PhoneNumber),1,1) <> '+'
        MESSAGE('El número debe incluir código país con +<13,10>Ejemplo: +573001234567','Error',ICON:Exclamation)
        SELECT(?PhoneNumber)
        CYCLE
      END
      IF ~WhatsAppMessage
        MESSAGE('Debe ingresar un mensaje','Error',ICON:Exclamation)
        SELECT(?WhatsAppMessage)
        CYCLE
      END
      IF ~WhatsAppServiceURL
        MESSAGE('Debe configurar la URL del servicio WhatsApp','Error',ICON:Exclamation)
        SELECT(?WhatsAppServiceURL)
        CYCLE
      END
      
      ! Copiar a variables globales
      GLO:FileName = FileName
      GLO:IdTransaccion = IdTransaccion
      GLO:NumDocumento = NumDocumento
      GLO:PhoneNumber = PhoneNumber
      GLO:WhatsAppMessage = WhatsAppMessage
      GLO:ServerURL = ServerURL
      GLO:WhatsAppServiceURL = WhatsAppServiceURL
      
      StatusMsg = ''
      DISPLAY()
      
      ! Ejecutar el proceso completo
      IF DoUploadAndSend()
        StatusMsg = CLIP(GLO:StatusMsg)
        StatusMsg = CLIP(StatusMsg) & '<13,10><13,10>════════════════════════════════<13,10>'
        StatusMsg = CLIP(StatusMsg) & '✅ PROCESO COMPLETADO EXITOSAMENTE<13,10>'
        StatusMsg = CLIP(StatusMsg) & '════════════════════════════════'
        MESSAGE('¡Archivo enviado exitosamente a WhatsApp!','Éxito',ICON:Asterisk)
      ELSE
        StatusMsg = CLIP(GLO:StatusMsg)
        StatusMsg = CLIP(StatusMsg) & '<13,10><13,10>════════════════════════════════<13,10>'
        StatusMsg = CLIP(StatusMsg) & '❌ ERROR EN EL PROCESO<13,10>'
        StatusMsg = CLIP(StatusMsg) & '════════════════════════════════'
      END
      DISPLAY()
      
    OF ?BtnClear
      StatusMsg = 'Limpiado. Listo para un nuevo envío.'
      DISPLAY()
      
    OF ?BtnClose
      POST(EVENT:CloseWindow)
    END
    
    CASE EVENT()
    OF EVENT:CloseWindow
      BREAK
    END
  END
  
  CLOSE(Window)
  RETURN

!---------------------------------------------------------------------------
DoUploadAndSend               PROCEDURE()
!Proceso completo: Upload a Blob Storage y envío a WhatsApp
!Retorna: TRUE si todo fue exitoso, FALSE si hubo error

blobUrl                       STRING(512)
fileName                      STRING(256)
success                       BYTE

  CODE
  success = FALSE
  GLO:StatusMsg = ''
  
  ! ═══════════════════════════════════════════════════════════════
  ! PASO 1: SUBIR ARCHIVO A AZURE BLOB STORAGE
  ! ═══════════════════════════════════════════════════════════════
  GLO:StatusMsg = CLIP(GLO:StatusMsg) & '🔄 PASO 1/2: Subiendo archivo a Azure Blob Storage...<13,10>'
  GLO:StatusMsg = CLIP(GLO:StatusMsg) & '────────────────────────────────<13,10>'
  GLO:StatusMsg = CLIP(GLO:StatusMsg) & 'Archivo: ' & CLIP(GLO:FileName) & '<13,10>'
  GLO:StatusMsg = CLIP(GLO:StatusMsg) & 'Servidor: ' & CLIP(GLO:ServerURL) & '<13,10><13,10>'
  
  blobUrl = UploadToBlobStorage(GLO:FileName, 'desarrollo', 'CE/2026', GLO:IdTransaccion, GLO:NumDocumento)
  
  IF ~blobUrl
    GLO:StatusMsg = CLIP(GLO:StatusMsg) & '❌ ERROR: No se pudo subir el archivo a Blob Storage<13,10>'
    RETURN FALSE
  END
  
  GLO:StatusMsg = CLIP(GLO:StatusMsg) & '✅ Archivo subido exitosamente!<13,10>'
  GLO:StatusMsg = CLIP(GLO:StatusMsg) & 'URL del Blob: ' & CLIP(blobUrl) & '<13,10><13,10>'
  
  ! ═══════════════════════════════════════════════════════════════
  ! PASO 2: ENVIAR A WHATSAPP VÍA SERVICIO PROPIO
  ! ═══════════════════════════════════════════════════════════════
  GLO:StatusMsg = CLIP(GLO:StatusMsg) & '🔄 PASO 2/2: Enviando a WhatsApp vía servicio propio...<13,10>'
  GLO:StatusMsg = CLIP(GLO:StatusMsg) & '────────────────────────────────<13,10>'
  GLO:StatusMsg = CLIP(GLO:StatusMsg) & 'Teléfono: ' & CLIP(GLO:PhoneNumber) & '<13,10>'
  GLO:StatusMsg = CLIP(GLO:StatusMsg) & 'Mensaje: ' & CLIP(GLO:WhatsAppMessage) & '<13,10><13,10>'
  
  ! Extraer solo el nombre del archivo
  fileName = SUB(GLO:FileName, INSTRING('\', GLO:FileName, 1, -1) + 1, LEN(GLO:FileName))
  
  IF SendToWhatsAppOwnService(blobUrl, GLO:PhoneNumber, GLO:WhatsAppMessage, fileName)
    GLO:StatusMsg = CLIP(GLO:StatusMsg) & '✅ Mensaje enviado a WhatsApp exitosamente!<13,10>'
    success = TRUE
  ELSE
    GLO:StatusMsg = CLIP(GLO:StatusMsg) & '❌ ERROR: No se pudo enviar a WhatsApp<13,10>'
  END
  
  RETURN success

!---------------------------------------------------------------------------
UploadToBlobStorage           PROCEDURE(STRING pFilePath, STRING pContainer, STRING pPath, |
                                        STRING pIdTrans, STRING pNumDoc)
!Sube un archivo a Azure Blob Storage
!Retorna: URL del blob con SAS token, o cadena vacía si hay error

curl                          TCurlHttpClass
res                           CURLcode
formcode                      CURLFORMcode
url                           STRING(512)
respfile                      CSTRING(256)
jsonResponse                  STRING(4096)
blobUrl                       STRING(512)
sslpeer                       BYTE

  CODE
  blobUrl = ''
  sslpeer = 0
  
  curl.Init()
  curl.SetSSLVerifyPeer(sslpeer)
  
  ! Construir URL
  url = CLIP(GLO:ServerURL)
  respfile = 'blob_upload_response.txt'
  
  ! Agregar campos del formulario
  formcode = curl.FormAdd('idtransaccion', CLIP(pIdTrans))
  IF formcode <> CURL_FORMADD_OK
    GLO:StatusMsg = CLIP(GLO:StatusMsg) & '❌ Error en FormAdd idtransaccion: '& curl.StrFormAddError(formcode) & '<13,10>'
    curl.FormFree()
    curl.Cleanup()
    RETURN blobUrl
  END
  
  formcode = curl.FormAdd('numdocumento', CLIP(pNumDoc))
  IF formcode <> CURL_FORMADD_OK
    GLO:StatusMsg = CLIP(GLO:StatusMsg) & '❌ Error en FormAdd numdocumento: '& curl.StrFormAddError(formcode) & '<13,10>'
    curl.FormFree()
    curl.Cleanup()
    RETURN blobUrl
  END
  
  formcode = curl.FormAddFile('file', CLIP(pFilePath), CLIP(GetMimeType(pFilePath)))
  IF formcode <> CURL_FORMADD_OK
    GLO:StatusMsg = CLIP(GLO:StatusMsg) & '❌ Error en FormAddFile: '& curl.StrFormAddError(formcode) & '<13,10>'
    curl.FormFree()
    curl.Cleanup()
    RETURN blobUrl
  END
  
  ! Ejecutar POST
  res = curl.FormPost(CLIP(url), respfile)
  
  IF res = CURLE_OK
    ! Leer respuesta JSON
    jsonResponse = ReadResponseFile(respfile)
    
    IF jsonResponse
      ! Extraer URL del blob
      blobUrl = GetBlobReadUrl(jsonResponse)
      
      IF ~blobUrl
        GLO:StatusMsg = CLIP(GLO:StatusMsg) & '❌ No se pudo extraer URL del blob de la respuesta<13,10>'
      END
    ELSE
      GLO:StatusMsg = CLIP(GLO:StatusMsg) & '❌ Respuesta vacía del servidor<13,10>'
    END
  ELSE
    GLO:StatusMsg = CLIP(GLO:StatusMsg) & '❌ Error en FormPost: '& curl.StrError(res) & '<13,10>'
  END
  
  curl.FormFree()
  curl.Cleanup()
  
  RETURN blobUrl

!---------------------------------------------------------------------------
SendToWhatsAppOwnService      PROCEDURE(STRING pFileUrl, STRING pPhone, STRING pCaption, STRING pFileName)
!Envía un archivo a WhatsApp usando tu servicio propio
!Retorna: TRUE si fue exitoso, FALSE si hubo error

curl                          TCurlHttpClass
res                           CURLcode
jsonBody                      STRING(2048)
respfile                      STRING(256)
jsonResponse                  STRING(4096)
success                       BYTE

  CODE
  success = FALSE
  
  curl.Init()
  
  ! Configurar SSL (por si el servicio está en HTTPS)
  curl.SetSSLVerifyHost(FALSE)
  curl.SetSSLVerifyPeer(FALSE)
  curl.SetSSLVersion(CURL_SSLVERSION_DEFAULT)
  
  ! Construir JSON body
  jsonBody = '<123>'&'<13,10>'&|
             '  "to": "'& CLIP(pPhone) &'",'&'<13,10>'&|
             '  "fileUrl": "'& CLIP(pFileUrl) &'",'&'<13,10>'&|
             '  "fileName": "'& CLIP(pFileName) &'",'&'<13,10>'&|
             '  "caption": "'& CLIP(pCaption) &'"'&'<13,10>'&|
             '<125>'
  
  GLO:StatusMsg = CLIP(GLO:StatusMsg) & 'JSON Request: ' & CLIP(jsonBody) & '<13,10><13,10>'
  
  ! Configurar método POST
  curl.SetCustomRequest('POST')
  
  ! Configurar headers para JSON
  curl.FreeHttpHeaders()
  curl.AddHttpHeader('Content-Type: application/json')
  curl.AddHttpHeader('Content-Length: '& LEN(CLIP(jsonBody)))
  curl.SetHttpHeaders()
  
  ! Ejecutar POST con SendRequest
  respfile = 'whatsapp_response.json'
  res = curl.SendRequest(CLIP(GLO:WhatsAppServiceURL), jsonBody, respfile)
  
  IF res = CURLE_OK
    jsonResponse = ReadResponseFile(respfile)
    GLO:StatusMsg = CLIP(GLO:StatusMsg) & 'Respuesta del servicio WhatsApp: ' & CLIP(jsonResponse) & '<13,10>'
    success = TRUE
  ELSIF res = -1
    GLO:StatusMsg = CLIP(GLO:StatusMsg) & '❌ No se pudo crear archivo de respuesta<13,10>'
  ELSE
    GLO:StatusMsg = CLIP(GLO:StatusMsg) & '❌ Error en Post: '& curl.StrError(res) & '<13,10>'
  END
  
  curl.Cleanup()
  
  RETURN success

!---------------------------------------------------------------------------
GetBlobReadUrl                PROCEDURE(STRING pJsonResponse)
!Extrae la URL de lectura del blob desde la respuesta JSON
!Retorna: URL del blob con SAS token

json                          JSONClass
str                           &STRING
readUrl                       STRING(512)

  CODE
  readUrl = ''
  
  IF ~pJsonResponse OR LEN(CLIP(pJsonResponse)) = 0
    RETURN readUrl
  END
  
  str &= NEW STRING(SIZE(pJsonResponse))
  str = pJsonResponse
  
  json.Start()
  json.SetTagCase(jf:CaseAsIs)
  json.LoadString(str)
  
  readUrl = json.GetValueByName('readUrl')
  
  DISPOSE(str)
  
  RETURN readUrl

!---------------------------------------------------------------------------
ReadResponseFile              PROCEDURE(STRING pFileName)
!Lee el contenido de un archivo de respuesta
!Retorna: Contenido del archivo como STRING

FileHandle                    FILE,DRIVER('DOS'),PRE(FIL),NAME(pFileName)
Record                          RECORD
Line                              STRING(32000)
                                END
                              END
Result                        STRING(32000)
TempLine                      STRING(32000)

  CODE
  Result = ''
  
  IF ~EXISTS(pFileName)
    RETURN Result
  END
  
  OPEN(FileHandle)
  IF ERRORCODE()
    RETURN Result
  END
  
  LOOP
    NEXT(FileHandle)
    IF ERRORCODE()
      BREAK
    END
    
    TempLine = FIL:Line
    Result = CLIP(Result) & CLIP(TempLine)
  END
  
  CLOSE(FileHandle)
  
  RETURN Result

!---------------------------------------------------------------------------
GetMimeType                   PROCEDURE(STRING pFileName)
!Retorna el MIME type basado en la extensión del archivo

ext                           STRING(10)
pos                           LONG

  CODE
  ! Encontrar la última posición del punto
  pos = INSTRING('.', pFileName, 1, -1)
  IF pos = 0
    RETURN 'application/octet-stream'
  END
  
  ext = UPPER(SUB(pFileName, pos + 1, LEN(pFileName)))
  
  CASE ext
  ! Documentos
  OF 'PDF'
    RETURN 'application/pdf'
  OF 'DOC'
    RETURN 'application/msword'
  OF 'DOCX'
    RETURN 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
  OF 'XLS'
    RETURN 'application/vnd.ms-excel'
  OF 'XLSX'
    RETURN 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
  OF 'PPT'
    RETURN 'application/vnd.ms-powerpoint'
  OF 'PPTX'
    RETURN 'application/vnd.openxmlformats-officedocument.presentationml.presentation'
  OF 'TXT'
    RETURN 'text/plain'
    
  ! Imágenes
  OF 'JPG' OROF 'JPEG'
    RETURN 'image/jpeg'
  OF 'PNG'
    RETURN 'image/png'
  OF 'GIF'
    RETURN 'image/gif'
  OF 'BMP'
    RETURN 'image/bmp'
    
  ! Audio
  OF 'MP3'
    RETURN 'audio/mpeg'
  OF 'OGG'
    RETURN 'audio/ogg'
  OF 'WAV'
    RETURN 'audio/wav'
    
  ! Video
  OF 'MP4'
    RETURN 'video/mp4'
  OF '3GP'
    RETURN 'video/3gpp'
    
  ELSE
    RETURN 'application/octet-stream'
  END

!---------------------------------------------------------------------------
UrlEncode                     PROCEDURE(STRING pText)
!Codifica una cadena para uso en URLs

Result                        STRING(1024)
i                             LONG
Char                          STRING(1)
CharCode                      LONG

  CODE
  Result = ''
  
  LOOP i = 1 TO LEN(CLIP(pText))
    Char = SUB(pText, i, 1)
    CharCode = VAL(Char)
    
    ! Caracteres que NO necesitan codificación
    IF (CharCode >= 48 AND CharCode <= 57) OR |  ! 0-9
       (CharCode >= 65 AND CharCode <= 90) OR |  ! A-Z
       (CharCode >= 97 AND CharCode <= 122) OR | ! a-z
       Char = '-' OR Char = '_' OR Char = '.' OR Char = '~'
      Result = CLIP(Result) & Char
    ELSE
      ! Codificar caracteres especiales
      Result = CLIP(Result) & '%' & FORMAT(CharCode, @N016B)
    END
  END
  
  RETURN Result
