  PROGRAM
!---------------------------------------------------------------------------
! TEST RÁPIDO - Envío a WhatsApp usando tu servicio propio
! Este programa de prueba simplificado te permite verificar rápidamente
! que tu servicio WhatsApp está funcionando correctamente.
!---------------------------------------------------------------------------

  PRAGMA('project(#compile libcurl.clw)')
  PRAGMA('project(#pragma link(libcurl.lib))')

  INCLUDE('libcurl.inc'),ONCE

  MAP
    TestWhatsAppService()
  END

  CODE
  TestWhatsAppService()
  RETURN

!---------------------------------------------------------------------------
TestWhatsAppService           PROCEDURE()

curl                          TCurlHttpClass
res                           CURLcode
jsonBody                      STRING(2048)
respfile                      STRING(256)
response                      STRING(4096)

! ══════════════════════════════════════════════════════════════════
! CONFIGURAR ESTOS VALORES PARA TU PRUEBA
! ══════════════════════════════════════════════════════════════════
phoneNumber                   STRING(20)
fileUrl                       STRING(512)
fileName                      STRING(100)
caption                       STRING(500)
serviceUrl                    STRING(256)
! ══════════════════════════════════════════════════════════════════

  CODE
  
  ! ════ CONFIGURACIÓN DE PRUEBA ════
  
  ! Tu número de WhatsApp (con código país)
  phoneNumber = '+573116800819'
  
  ! URL de un archivo en tu Blob Storage
  ! (Debe ser una URL válida con SAS token)
  fileUrl = 'https://blobdxlab.blob.core.windows.net/desarrollo/2026/IART/2026-03-12T02-57-36-483Z_TEST_PDF.pdf'
  
  ! Nombre del archivo
  fileName = 'test_documento.pdf'
  
  ! Mensaje que acompañará al archivo
  caption = '🧪 PRUEBA - Archivo enviado desde Clarion 11 a las ' & FORMAT(CLOCK(),@T4)
  
  ! URL de tu servicio WhatsApp
  serviceUrl = 'http://localhost:8085/whatsapp/send-file'
  
  ! ════════════════════════════════════════════════════════════════
  
  MESSAGE('═══ TEST DE SERVICIO WHATSAPP ═══<13,10><13,10>' & |
          'Teléfono: ' & CLIP(phoneNumber) & '<13,10>' & |
          'Archivo: ' & CLIP(fileName) & '<13,10>' & |
          'Servicio: ' & CLIP(serviceUrl) & '<13,10><13,10>' & |
          'Presiona OK para continuar...', |
          'Test WhatsApp', ICON:Asterisk)
  
  ! Inicializar libcurl
  curl.Init()
  
  ! Configurar SSL (por si el servicio está en HTTPS)
  curl.SetSSLVerifyHost(FALSE)
  curl.SetSSLVerifyPeer(FALSE)
  curl.SetSSLVersion(CURL_SSLVERSION_DEFAULT)
  
  ! ════ CONSTRUIR JSON ════
  jsonBody = '<123>'&'<13,10>'&|
             '  "to": "'& CLIP(phoneNumber) &'",'&'<13,10>'&|
             '  "fileUrl": "'& CLIP(fileUrl) &'",'&'<13,10>'&|
             '  "fileName": "'& CLIP(fileName) &'",'&'<13,10>'&|
             '  "caption": "'& CLIP(caption) &'"'&'<13,10>'&|
             '<125>'
  
  MESSAGE('JSON que se enviará:<13,10><13,10>' & CLIP(jsonBody) & '<13,10><13,10>' & |
          'Presiona OK para enviar...', |
          'JSON Request', ICON:Asterisk)
  
  ! ════ CONFIGURAR MÉTODO POST ════
  curl.SetCustomRequest('POST')
  
  ! ════ CONFIGURAR HEADERS PARA JSON ════
  curl.FreeHttpHeaders()
  curl.AddHttpHeader('Content-Type: application/json')
  curl.AddHttpHeader('Content-Length: '& LEN(CLIP(jsonBody)))
  curl.SetHttpHeaders()
  
  ! ════ EJECUTAR POST CON SENDREQUEST ════
  respfile = 'test_whatsapp_response.json'
  res = curl.SendRequest(CLIP(serviceUrl), jsonBody, respfile)
  
  ! ════ EVALUAR RESULTADO ════
  IF res = CURLE_OK
    ! Leer respuesta
    response = ReadResponseFile(respfile)
    
    MESSAGE('✅ ÉXITO!<13,10><13,10>' & |
            'El mensaje fue enviado al servicio WhatsApp.<13,10><13,10>' & |
            '═══ RESPUESTA DEL SERVICIO ═══<13,10>' & |
            CLIP(response) & '<13,10><13,10>' & |
            'Verifica tu WhatsApp: ' & CLIP(phoneNumber), |
            'Test Exitoso', ICON:Asterisk)
  ELSIF res = -1
    MESSAGE('❌ ERROR<13,10><13,10>' & |
            'No se pudo crear el archivo de respuesta.' & '<13,10><13,10>' & |
            'Verifica permisos de escritura en el directorio.', |
            'Error', ICON:Exclamation)
  ELSE
    MESSAGE('❌ ERROR EN LA COMUNICACIÓN<13,10><13,10>' & |
            'Error libcurl: ' & curl.StrError(res) & '<13,10><13,10>' & |
            'Posibles causas:<13,10>' & |
            '- El servicio WhatsApp no está corriendo<13,10>' & |
            '- La URL del servicio es incorrecta<13,10>' & |
            '- Hay un problema de red/firewall<13,10><13,10>' & |
            'URL usada: ' & CLIP(serviceUrl), |
            'Error', ICON:Exclamation)
  END
  
  curl.Cleanup()
  
  RETURN


!---------------------------------------------------------------------------
ReadResponseFile              PROCEDURE(STRING pFileName)
!Lee el contenido de un archivo de respuesta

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
