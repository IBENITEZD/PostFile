  PROGRAM


  PRAGMA('project(#compile libcurl.clw)')
  PRAGMA('project(#pragma link(libcurl.lib))')
  PRAGMA('project(#compile jFiles.clw)')

  INCLUDE('libcurl.inc'),ONCE
  INCLUDE('jFiles.inc'),ONCE

  MAP
    MainWindow()
    DoUpload(), LONG
    ReadBlobUrl(STRING pBlobUrl), STRING
    ParseBlobResponse(STRING pJsonResponse), STRING
    ReadResponseFile(STRING pFileName), STRING
    GetMimeType(STRING pFileName), STRING
    BuildBlobUrl(STRING pContainer, STRING pBlobName, LONG pMinutes), STRING
    UrlEncode(STRING pText), STRING
  END

GLO:FileName                  CSTRING(256)
GLO:IdTransaccion             CSTRING(33)
GLO:NumDocumento              CSTRING(33)
GLO:ServerURL                 CSTRING(256)
GLO:StatusMsg                 STRING(1024)

  CODE
  MainWindow()
  RETURN

!---------------------------------------------------------------------------
MainWindow                    PROCEDURE()

FileName                      CSTRING(256)
IdTransaccion                 CSTRING(33)
NumDocumento                  CSTRING(33)
ServerURL                     CSTRING(256)
StatusMsg                     STRING(1024)

Window                        WINDOW('Upload de Archivos con libcurl'),AT(,,450,300),CENTER,GRAY,SYSTEM,|
                                MAX,RESIZE
                                PANEL,AT(5,5,440,240),USE(?Panel1),BEVEL(-1)
                                  PROMPT('Archivo a enviar:'),AT(15,20),USE(?PromptFile)
                                  ENTRY(@s255),AT(15,35,350,13),USE(FileName),REQ
                                  BUTTON('...'),AT(370,35,45,13),USE(?BtnBrowse)
                                  PROMPT('ID Transacción:'),AT(15,60),USE(?PromptTrans)
                                  ENTRY(@s32),AT(15,75,150,13),USE(IdTransaccion),REQ
                                  PROMPT('Núm. Documento:'),AT(180,60),USE(?PromptDoc)
                                  ENTRY(@s32),AT(180,75,150,13),USE(NumDocumento),REQ
                                  PROMPT('URL Servidor:'),AT(15,100),USE(?PromptURL)
                                  ENTRY(@s255),AT(15,115,410,13),USE(ServerURL),REQ
                                  BUTTON('SUBIR ARCHIVO'),AT(165,145,120,30),USE(?BtnUpload),FONT(,12,,FONT:bold),DEFAULT
                                  TEXT,AT(15,185,410,50),USE(StatusMsg),VSCROLL,READONLY
                                PANEL,AT(5,250,440,45),USE(?Panel2),BEVEL(-1)
                                  BUTTON('Limpiar'),AT(150,260,70,25),USE(?BtnClear)
                                  BUTTON('Salir'),AT(230,260,70,25),USE(?BtnClose)
                              END

  CODE
  ! Valores por defecto
  ServerURL = 'http://localhost:8085/upload?container=desarrollo&path=CE/2026'
  IdTransaccion = 'LAB'
  NumDocumento = '0100058495'
  FileName = 'C:\Aenviar\REPORTE.PDF'
  StatusMsg = 'Listo para subir archivo...'
  
  OPEN(Window)
  
  ACCEPT
    CASE ACCEPTED()
    OF ?BtnBrowse
      FileName = FILEDIALOG('Seleccionar archivo',FileName,'PDF|*.PDF|Imágenes|*.JPG;*.JPEG;*.PNG;*.GIF;*.BMP|XML|*.XML|Texto|*.TXT|Todos|*.*',FILE:LongName)
      DISPLAY()
      
    OF ?BtnUpload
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
      
      GLO:FileName = FileName
      GLO:IdTransaccion = IdTransaccion
      GLO:NumDocumento = NumDocumento
      GLO:ServerURL = ServerURL
      
      StatusMsg = 'Subiendo archivo...<13,10>'
      DISPLAY()
      
      IF DoUpload()
        StatusMsg = CLIP(GLO:StatusMsg)
        MESSAGE('Upload completado exitosamente!','Éxito',ICON:Asterisk)
      ELSE
        StatusMsg = CLIP(GLO:StatusMsg)
      END
      DISPLAY()
      
    OF ?BtnClear
      StatusMsg = 'Listo para subir archivo...'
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
DoUpload                      PROCEDURE()

curl                            TCurlHttpClass
res                             CURLcode
formcode                        CURLFORMcode
respfile                        CSTRING(256)
success                         LONG
JsonResponse                    STRING(4096)
ExtractedUrl                    STRING(512)
json                            JSONClass
str                             &STRING
sslpeer                         BYTE

  CODE
  success = FALSE
  sslpeer = 0
  
  curl.Init()
  
  ! Desactivar verificación SSL para conexiones HTTPS
  curl.SetSSLVerifyPeer(sslpeer)
  
  respfile = 'upload_response.txt'
  
  ! Agregar campo idtransaccion
  formcode = curl.FormAdd('idtransaccion', CLIP(GLO:IdTransaccion))
  IF formcode <> CURL_FORMADD_OK
    GLO:StatusMsg = CLIP(GLO:StatusMsg) & '<13,10>Error agregando idtransaccion: '& curl.StrFormAddError(formcode)
    MESSAGE('Error agregando idtransaccion: '& curl.StrFormAddError(formcode), 'Error Form', ICON:Exclamation)
    RETURN success
  END
  
  ! Agregar campo numdocumento
  formcode = curl.FormAdd('numdocumento', CLIP(GLO:NumDocumento))
  IF formcode <> CURL_FORMADD_OK
    GLO:StatusMsg = CLIP(GLO:StatusMsg) & '<13,10>Error agregando numdocumento: '& curl.StrFormAddError(formcode)
    MESSAGE('Error agregando numdocumento: '& curl.StrFormAddError(formcode), 'Error Form', ICON:Exclamation)
    RETURN success
  END
  
  ! Agregar campo file (archivo) con detección automática de tipo
  formcode = curl.FormAddFile('file', CLIP(GLO:FileName), CLIP(GetMimeType(GLO:FileName)))
  IF formcode <> CURL_FORMADD_OK
    GLO:StatusMsg = CLIP(GLO:StatusMsg) & '<13,10>Error agregando archivo: '& curl.StrFormAddError(formcode)
    MESSAGE('Error agregando archivo: '& curl.StrFormAddError(formcode), 'Error Form', ICON:Exclamation)
    RETURN success
  END
  
  GLO:StatusMsg = CLIP(GLO:StatusMsg) & '<13,10>Conectando al servidor...'
  
  ! Ejecutar POST con formulario multipart
  res = curl.FormPost(CLIP(GLO:ServerURL), respfile)
  
  IF res = 0  ! CURLE_OK = 0 (operación exitosa)
    success = TRUE
    
    ! Debug: mostrar el archivo que se va a leer
    GLO:StatusMsg = CLIP(GLO:StatusMsg) & '<13,10>Archivo de respuesta: ' & CLIP(respfile)
    
    ! Leer respuesta una sola vez
    JsonResponse = ReadResponseFile(respfile)
    
    ! Mostrar la respuesta completa
    GLO:StatusMsg = CLIP(GLO:StatusMsg) & '<13,10><13,10>═══ RESPUESTA DEL SERVIDOR ═══<13,10>'
    GLO:StatusMsg = CLIP(GLO:StatusMsg) & JsonResponse
    
    ! Parsear JSON con jFiles2
    str &= NEW STRING(SIZE(JsonResponse))
    str = JsonResponse
    json.Start()
    json.SetTagCase(jf:CaseAsIs)
    json.LoadString(str)
    
    ! Extraer y mostrar la URL del JSON
    ExtractedUrl = json.GetValueByName('url')
    GLO:StatusMsg = CLIP(GLO:StatusMsg) & '<13,10><13,10>═══ URL DEL ARCHIVO ═══<13,10>'
    GLO:StatusMsg = CLIP(GLO:StatusMsg) & ExtractedUrl & '<13,10>'
    
    ! Limpiar memoria
    DISPOSE(str)
  ELSE
    GLO:StatusMsg = CLIP(GLO:StatusMsg) & '<13,10>Upload falló: '& curl.StrError(res)
    MESSAGE('Upload falló: '& curl.StrError(res), 'Error libcurl', ICON:Exclamation)
  END
  
  ! Limpiar formulario
  curl.FormFree()
  curl.Cleanup()
  
  RETURN success

!---------------------------------------------------------------------------
ReadResponseFile              PROCEDURE(STRING pFileName)

ResponseText                    &STRING
Result                          STRING(8192)
FileHandle                      FILE,DRIVER('DOS'),PRE(FIL)
                                  RECORD
                                    Line STRING(8192)
                                  END
                                END
FileSize                        LONG

  CODE
  ! Verificar si el archivo existe
  IF ~EXISTS(pFileName)
    RETURN 'No se generó archivo de respuesta: ' & CLIP(pFileName)
  END
  
  ! Obtener tamaño del archivo
  FileSize = BYTES(pFileName)
  
  ! Intentar con curl::GetFileContents primero
  ResponseText = curl::GetFileContents(pFileName)
  
  ! Si curl::GetFileContents falla, leer manualmente
  IF NOT ResponseText
    ! Leer archivo manualmente
    FIL:NAME = pFileName
    OPEN(FileHandle)
    IF ERRORCODE()
      RETURN 'Error al abrir archivo (código: ' & ERRORCODE() & '): ' & CLIP(pFileName)
    END
    
    SET(FileHandle)
    NEXT(FileHandle)
    IF ~ERRORCODE()
      Result = FIL:Line
    ELSE
      Result = 'Error al leer línea del archivo'
    END
    CLOSE(FileHandle)
    
    RETURN Result
  END
  
  ! Si ResponseText existe, copiar su contenido
  IF LEN(ResponseText) = 0
    DISPOSE(ResponseText)
    RETURN 'Respuesta vacía del servidor (archivo: ' & CLIP(pFileName) & ', size: 0, bytes: ' & FileSize & ')'
  END
  
  ! Copiar el contenido de la referencia a una variable STRING
  Result = ResponseText
  
  ! Liberar la memoria de la referencia
  DISPOSE(ResponseText)
  
  RETURN Result

!---------------------------------------------------------------------------
GetMimeType                   PROCEDURE(STRING pFileName)

FileExt                         STRING(10)
MimeType                        STRING(50)
DotPos                          LONG

  CODE
  ! Obtener la extensión del archivo - buscar el último punto de derecha a izquierda
  DotPos = INSTRING('.', pFileName, -1, LEN(CLIP(pFileName)))
  IF DotPos = 0
    RETURN 'application/octet-stream'  ! Tipo por defecto si no hay extensión
  END
  
  FileExt = UPPER(SUB(pFileName, DotPos + 1, LEN(pFileName)))  ! Obtener extensión en mayúsculas
  
  ! Determinar el MIME type según la extensión
  CASE FileExt
  OF 'PDF'
    MimeType = 'application/pdf'
    
  OF 'JPG'
  OROF 'JPEG'
    MimeType = 'image/jpeg'
    
  OF 'PNG'
    MimeType = 'image/png'
    
  OF 'GIF'
    MimeType = 'image/gif'
    
  OF 'BMP'
    MimeType = 'image/bmp'
    
  OF 'XML'
    MimeType = 'application/xml'
    
  OF 'JSON'
    MimeType = 'application/json'
    
  OF 'TXT'
    MimeType = 'text/plain'
    
  OF 'HTML'
  OROF 'HTM'
    MimeType = 'text/html'
    
  OF 'CSS'
    MimeType = 'text/css'
    
  OF 'JS'
    MimeType = 'application/javascript'
    
  OF 'ZIP'
    MimeType = 'application/zip'
    
  OF 'RAR'
    MimeType = 'application/x-rar-compressed'
    
  OF 'DOC'
    MimeType = 'application/msword'
    
  OF 'DOCX'
    MimeType = 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
    
  OF 'XLS'
    MimeType = 'application/vnd.ms-excel'
    
  OF 'XLSX'
    MimeType = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
    
  OF 'PPT'
    MimeType = 'application/vnd.ms-powerpoint'
    
  OF 'PPTX'
    MimeType = 'application/vnd.openxmlformats-officedocument.presentationml.presentation'
    
  ELSE
    MimeType = 'application/octet-stream'  ! Tipo genérico para archivos desconocidos
  END
  
  RETURN MimeType

!---------------------------------------------------------------------------
ReadBlobUrl                   PROCEDURE(STRING pBlobUrl)

curl                            TCurlHttpClass
res                             CURLcode
ResponseText                    STRING(32768)
sslpeer                         BYTE

  CODE
  sslpeer = 0
  
  curl.Init()
  
  ! Desactivar verificación SSL para conexiones HTTPS
  curl.SetSSLVerifyPeer(sslpeer)
  
  ! Configurar para GET
  res = curl.SetHttpGET(TRUE)
  IF res <> CURLE_OK
    RETURN 'Error configurando GET: ' & curl.StrError(res)
  END
  
  ! Enviar petición GET y obtener respuesta en STRING
  res = curl.SendRequestStr(CLIP(pBlobUrl), '', ResponseText)
  
  IF res = CURLE_OK
    RETURN ResponseText
  ELSE
    RETURN 'Error en petición GET: ' & curl.StrError(res)
  END