  PROGRAM


  PRAGMA('project(#compile libcurl.clw)')
  PRAGMA('project(#pragma link(libcurl.lib))')
  PRAGMA('project(#compile jFiles.clw)')

  INCLUDE('libcurl.inc'),ONCE
  INCLUDE('jFiles.inc'),ONCE

  MAP
    ReadBlobUrl(STRING pBlobUrl), STRING
    ParseBlobResponse(STRING pJsonResponse), STRING
    ReadResponseFile(STRING pFileName), STRING
    BuildBlobUrl(STRING pContainer, STRING pBlobName, LONG pMinutes), STRING
    UrlEncode(STRING pText), STRING
  END

  CODE
  ! Parámetros de entrada
  Container                     STRING(100)
  BlobName                      STRING(256)
  Minutes                       LONG
  
  ! Variables de trabajo
  BlobUrl                       STRING(512)
  Response                      STRING(8192)
  ParsedResult                  STRING(2048)
  
  ! Valores de ejemplo (puedes cambiarlos según necesites)
  Container = 'desarrollo'
  BlobName = '2026/ORD/2026-02-24T20-29-20-455Z_Comprobante_Pago.pdf'
  Minutes = 15
  
  ! Construir la URL con los parámetros
  BlobUrl = BuildBlobUrl(Container, BlobName, Minutes)
  
  MESSAGE('Ejecutando petición GET a blob/read-url...', 'Info', ICON:Asterisk)
  
  ! Realizar la petición GET
  Response = ReadBlobUrl(BlobUrl)
  
  ! Mostrar la respuesta cruda JSON
  MESSAGE(CLIP(Response), 'Respuesta JSON del Servidor', ICON:Asterisk)
  
  ! Parsear y mostrar los datos extraídos
  ParsedResult = ParseBlobResponse(Response)
  MESSAGE(CLIP(ParsedResult), 'Datos Extraídos', ICON:Asterisk)
  
  RETURN

!---------------------------------------------------------------------------
ReadBlobUrl                   PROCEDURE(STRING pBlobUrl)

curl                            TCurlHttpClass
res                             CURLcode
ResponseText                    STRING(32768)
OutputFile                      FILE,DRIVER('DOS'),PRE(OUT)
                                  RECORD
                                    Line STRING(32768)
                                  END
                                END
OutputFileName                  STRING(255)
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
    ! Guardar respuesta en archivo de texto
    OutputFileName = 'blob_response.txt'
    OUT:NAME = OutputFileName
    CREATE(OutputFile)
    OPEN(OutputFile)
    IF ~ERRORCODE()
      OUT:Line = ResponseText
      ADD(OutputFile)
      CLOSE(OutputFile)
    END
    
    RETURN ResponseText
  ELSE
    RETURN 'Error en petición GET: ' & curl.StrError(res)
  END

!---------------------------------------------------------------------------
ParseBlobResponse             PROCEDURE(STRING pJsonResponse)

json                            JSONClass
str                             &STRING
Result                          STRING(2048)
OkValue                         STRING(20)
Container                       STRING(100)
BlobName                        STRING(256)
ReadUrl                         STRING(512)
ExpiresOn                       STRING(50)

  CODE
  Result = ''
  
  ! Verificar si hay respuesta
  IF ~pJsonResponse OR LEN(CLIP(pJsonResponse)) = 0
    Result = 'Error: Respuesta vacía del servidor'
    RETURN Result
  END
  
  ! Crear referencia para parsear JSON
  str &= NEW STRING(SIZE(pJsonResponse))
  str = pJsonResponse
  
  ! Iniciar parser JSON
  json.Start()
  json.SetTagCase(jf:CaseAsIs)
  json.LoadString(str)
  
  ! Extraer campos del JSON
  OkValue = json.GetValueByName('ok')
  Container = json.GetValueByName('container')
  BlobName = json.GetValueByName('blobName')
  ReadUrl = json.GetValueByName('readUrl')
  ExpiresOn = json.GetValueByName('expiresOn')
  
  ! Construir resultado formateado
  Result = '═══ DATOS DEL BLOB ═══<13,10><13,10>'
  Result = CLIP(Result) & 'Estado: ' & CHOOSE(UPPER(CLIP(OkValue)) = 'TRUE', '✓ Exitoso', '✗ Error') & '<13,10><13,10>'
  Result = CLIP(Result) & 'Contenedor: ' & CLIP(Container) & '<13,10>'
  Result = CLIP(Result) & 'Archivo: ' & CLIP(BlobName) & '<13,10><13,10>'
  Result = CLIP(Result) & '═══ URL DE LECTURA ═══<13,10>'
  Result = CLIP(Result) & CLIP(ReadUrl) & '<13,10><13,10>'
  Result = CLIP(Result) & 'Expira: ' & CLIP(ExpiresOn) & '<13,10>'
  
  ! Limpiar memoria
  DISPOSE(str)
  
  RETURN Result

!---------------------------------------------------------------------------
BuildBlobUrl                  PROCEDURE(STRING pContainer, STRING pBlobName, LONG pMinutes)

BaseUrl                         STRING(256)
EncodedBlobName                 STRING(512)
FullUrl                         STRING(1024)

  CODE
  BaseUrl = 'http://localhost:8085/blob/read-url?'
  
  ! Codificar el blobName (necesario para caracteres como /, :, etc.)
  EncodedBlobName = UrlEncode(pBlobName)
  
  ! Construir la URL completa
  FullUrl = CLIP(BaseUrl) & 'container=' & CLIP(pContainer) & |
           '&blobName=' & CLIP(EncodedBlobName) & |
           '&minutes=' & CLIP(FORMAT(pMinutes, @n_))
  
  RETURN FullUrl

!---------------------------------------------------------------------------
UrlEncode                     PROCEDURE(STRING pText)

Result                          STRING(1024)
i                               LONG
Char                            STRING(1)
CharCode                        LONG

  CODE
  Result = ''
  
  LOOP i = 1 TO LEN(CLIP(pText))
    Char = SUB(pText, i, 1)
    CharCode = VAL(Char)
    
    ! Caracteres que NO necesitan codificación (alfanuméricos)
    IF (CharCode >= 48 AND CharCode <= 57) OR |  ! 0-9
       (CharCode >= 65 AND CharCode <= 90) OR |  ! A-Z
       (CharCode >= 97 AND CharCode <= 122) OR | ! a-z
       Char = '-' OR Char = '_' OR Char = '.' OR Char = '~'
      Result = CLIP(Result) & Char
    ELSE
      ! Codificar caracteres especiales
      CASE Char
      OF ' '
        Result = CLIP(Result) & '%20'
      OF '/'
        Result = CLIP(Result) & '%2F'
      OF ':'
        Result = CLIP(Result) & '%3A'
      OF '?'
        Result = CLIP(Result) & '%3F'
      OF '#'
        Result = CLIP(Result) & '%23'
      OF '['
        Result = CLIP(Result) & '%5B'
      OF ']'
        Result = CLIP(Result) & '%5D'
      OF '@'
        Result = CLIP(Result) & '%40'
      OF '!'
        Result = CLIP(Result) & '%21'
      OF '$'
        Result = CLIP(Result) & '%24'
      OF '&'
        Result = CLIP(Result) & '%26'
      OF "'"
        Result = CLIP(Result) & '%27'
      OF '('
        Result = CLIP(Result) & '%28'
      OF ')'
        Result = CLIP(Result) & '%29'
      OF '*'
        Result = CLIP(Result) & '%2A'
      OF '+'
        Result = CLIP(Result) & '%2B'
      OF ','
        Result = CLIP(Result) & '%2C'
      OF ';'
        Result = CLIP(Result) & '%3B'
      OF '='
        Result = CLIP(Result) & '%3D'
      ELSE
        ! Para otros caracteres, usar formato hexadecimal genérico
        Result = CLIP(Result) & '%' & FORMAT(CharCode, @N02BH)
      END
    END
  END
  
  RETURN Result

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

