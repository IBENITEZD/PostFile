  PROGRAM


  PRAGMA('project(#compile libcurl.clw)')
  PRAGMA('project(#pragma link(libcurl.lib))')
  PRAGMA('project(#compile jFiles.clw)')

  INCLUDE('libcurl.inc'),ONCE
  INCLUDE('jFiles.inc'),ONCE

  MAP
    CheckServerHealth(STRING pHealthUrl), BYTE
    ParseHealthResponse(STRING pJsonResponse, *BYTE pSqlConnected), BYTE
  END

  CODE
  ! URL del endpoint de health check
  HealthUrl                     STRING(256)
  ServerStatus                  BYTE
  SqlConnected                  BYTE
  StatusMsg                     STRING(512)
  
  HealthUrl = 'http://localhost:8085/health'
  
  MESSAGE('Verificando estado del servidor...', 'Health Check', ICON:Asterisk)
  
  ! Realizar verificación del servidor
  ServerStatus = CheckServerHealth(HealthUrl)
  
  IF ServerStatus = TRUE
    MESSAGE('✓ Servidor ACTIVO' & '<13,10><13,10>' & |
            'El servidor está funcionando correctamente.', |
            'Estado del Servidor', ICON:Asterisk)
  ELSE
    MESSAGE('✗ Servidor NO DISPONIBLE' & '<13,10><13,10>' & |
            'El servidor no responde o retornó un estado negativo.', |
            'Estado del Servidor', ICON:Exclamation)
  END
  
  RETURN

!---------------------------------------------------------------------------
CheckServerHealth             PROCEDURE(STRING pHealthUrl)

curl                            TCurlHttpClass
res                             CURLcode
ResponseText                    STRING(4096)
ServerOk                        BYTE
SqlConnected                    BYTE
OutputFile                      FILE,DRIVER('DOS'),PRE(OUT)
                                  RECORD
                                    Line STRING(4096)
                                  END
                                END
OutputFileName                  STRING(255)
sslpeer                         BYTE

  CODE
  ServerOk = FALSE
  sslpeer = 0
  
  curl.Init()
  
  ! Desactivar verificación SSL para conexiones HTTPS
   curl.SetSSLVerifyPeer(sslpeer)
  
  ! Configurar para GET
  res = curl.SetHttpGET(TRUE)
  IF res <> CURLE_OK
    MESSAGE('Error configurando GET: ' & curl.StrError(res), 'Error', ICON:Exclamation)
    RETURN ServerOk
  END
  
  ! Enviar petición GET y obtener respuesta en STRING
  res = curl.SendRequestStr(CLIP(pHealthUrl), '', ResponseText)
  
  IF res = CURLE_OK
    ! Guardar respuesta en archivo de texto para referencia
    OutputFileName = 'health_check_response.txt'
    OUT:NAME = OutputFileName
    CREATE(OutputFile)
    OPEN(OutputFile)
    IF ~ERRORCODE()
      OUT:Line = ResponseText
      ADD(OutputFile)
      CLOSE(OutputFile)
    END
    
    ! Parsear la respuesta JSON para verificar el estado
    ServerOk = ParseHealthResponse(ResponseText, SqlConnected)
  ELSE
    MESSAGE('Error en petición GET: ' & curl.StrError(res), 'Error HTTP', ICON:Exclamation)
    ServerOk = FALSE
  END
  
  RETURN ServerOk

!---------------------------------------------------------------------------
ParseHealthResponse           PROCEDURE(STRING pJsonResponse, *BYTE pSqlConnected)

json                            JSONClass
jsonSql                         &JSONClass
str                             &STRING
OkValue                         STRING(20)
ConnectedValue                  STRING(20)
IsServerOk                      BYTE

  CODE
  IsServerOk = FALSE
  
  ! Verificar si hay respuesta
  IF ~pJsonResponse OR LEN(CLIP(pJsonResponse)) = 0
    RETURN IsServerOk
  END
  
  ! Crear referencia para parsear JSON
  str &= NEW STRING(SIZE(pJsonResponse))
  str = pJsonResponse
  
  ! Iniciar parser JSON
  json.Start()
  json.SetTagCase(jf:CaseAsIs)
  json.LoadString(str)
  
  ! Extraer el campo "ok" del JSON
  OkValue = json.GetValueByName('ok')
  
  ! Verificar si ok = true
  IF UPPER(CLIP(OkValue)) = 'TRUE'
    IsServerOk = TRUE
  ELSE
    IsServerOk = FALSE
  END
  
  ! Obtener referencia al objeto "sql" y extraer "connected"
  jsonSql &= json.GetByName('sql')
  IF NOT jsonSql &= NULL
    ConnectedValue = jsonSql.GetValueByName('connected')
  END
  
  ! Verificar si sql.connected = true y retornarlo por referencia
  IF UPPER(CLIP(ConnectedValue)) = 'TRUE'
    pSqlConnected = TRUE
  ELSE
    pSqlConnected = FALSE
  END
  
  ! Limpiar memoria
  DISPOSE(str)
  
  RETURN IsServerOk
