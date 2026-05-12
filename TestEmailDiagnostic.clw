!---------------------------------------------------------------------------
! TEST DIAGNÓSTICO PARA SENDEMAIL - Muestra errores detallados
!---------------------------------------------------------------------------

  PRAGMA('project(#compile libcurl.clw)')
  PRAGMA('project(#pragma link(libcurl.lib))')

  INCLUDE('libcurl.inc'),ONCE
  INCLUDE('StringTheory.inc'),ONCE

  MAP
    TestEmailDiagnostic()
  END

  CODE
  TestEmailDiagnostic()
  RETURN

!---------------------------------------------------------------------------
TestEmailDiagnostic           PROCEDURE()

curl                          TCurlHttpClass
res                           CURLcode
jsonBody                      STRING(2048)
respfile                      STRING(256)
response                      STRING(4096)
azureUrl                      STRING(1024)
httpCode                      LONG
errorMsg                      STRING(4096)

  CODE
  
  ! URL de Azure Logic Apps
  azureUrl = 'https://prod-16.northcentralus.logic.azure.com:443/workflows/f813afc0ca4b44fda7fb896f16241524/triggers/When_a_HTTP_request_is_received/paths/invoke?api-version=2016-10-01&sp=%2Ftriggers%2FWhen_a_HTTP_request_is_received%2Frun&sv=1.0&sig=eor765_bm2JVL_5tAwdq50Q4_IQZxJWsQOiDX5BhzzM'
  
  MESSAGE('═══ TEST DE CONEXIÓN A AZURE LOGIC APPS ═══<13,10><13,10>' & |
          'URL: ' & CLIP(azureUrl) & '<13,10><13,10>' & |
          'Este test enviará un JSON simple para verificar<13,10>' & |
          'la conectividad con Azure.<13,10><13,10>' & |
          'Presiona OK para continuar...', 'Test Email', ICON:Asterisk)
  
  ! JSON simple de prueba
  jsonBody = '<123><13,10>' & |
             '  "email": ["ivan@doxasistemas.com"],<13,10>' & |
             '  "copy": ["ivan_dariob@hotmail.com"],<13,10>' & |
             '  "subject": "Test desde Clarion - Diagnóstico",<13,10>' & |
             '  "message": "<p>Este es un mensaje de prueba</p>"<13,10>' & |
             '<125>'
  
  ! Inicializar libcurl
  curl.Init()
  
  ! Configurar SSL
  curl.SetSSLVerifyHost(FALSE)
  curl.SetSSLVerifyPeer(FALSE)
  curl.SetSSLVersion(CURL_SSLVERSION_DEFAULT)
  
  ! Configurar método POST
  curl.SetCustomRequest('POST')
  
  ! Configurar headers para JSON
  curl.FreeHttpHeaders()
  curl.AddHttpHeader('Content-Type: application/json')
  curl.AddHttpHeader('Content-Length: '& LEN(CLIP(jsonBody)))
  curl.SetHttpHeaders()
  
  ! Archivo de respuesta
  respfile = 'test_email_response.json'
  
  MESSAGE('⏳ Enviando petición a Azure...<13,10><13,10>' & |
          'Esperando respuesta...', 'Conectando', ICON:Asterisk)
  
  ! Ejecutar POST
  res = curl.SendRequest(CLIP(azureUrl), jsonBody, respfile)
  
  ! Construir mensaje detallado
  errorMsg = '═══════════════════════════════════════<13,10>'
  errorMsg = CLIP(errorMsg) & '  RESULTADO DEL TEST<13,10>'
  errorMsg = CLIP(errorMsg) & '═══════════════════════════════════════<13,10><13,10>'
  
  IF res = CURLE_OK
    httpCode = curl.GetResponseCode()
    
    errorMsg = CLIP(errorMsg) & '✅ ¡CONEXIÓN EXITOSA!<13,10><13,10>'
    errorMsg = CLIP(errorMsg) & 'Código HTTP: ' & httpCode & '<13,10><13,10>'
    
    IF EXISTS(respfile)
      response = ReadFile(respfile)
      errorMsg = CLIP(errorMsg) & 'Respuesta del servidor:<13,10>'
      errorMsg = CLIP(errorMsg) & CLIP(response) & '<13,10><13,10>'
      
      IF httpCode = 200 OR httpCode = 202
        errorMsg = CLIP(errorMsg) & '✅✅✅ ¡EMAIL ENVIADO CORRECTAMENTE! ✅✅✅<13,10><13,10>'
        errorMsg = CLIP(errorMsg) & 'El servicio de email está funcionando.<13,10>'
        errorMsg = CLIP(errorMsg) & 'Verifica tu bandeja de entrada.'
      ELSIF httpCode = 400
        errorMsg = CLIP(errorMsg) & '⚠️ ERROR 400: Solicitud incorrecta<13,10>'
        errorMsg = CLIP(errorMsg) & 'El JSON enviado tiene un formato incorrecto<13,10>'
        errorMsg = CLIP(errorMsg) & 'o faltan campos requeridos.'
      ELSIF httpCode = 401
        errorMsg = CLIP(errorMsg) & '⚠️ ERROR 401: No autorizado<13,10>'
        errorMsg = CLIP(errorMsg) & 'La URL del Logic App puede estar vencida<13,10>'
        errorMsg = CLIP(errorMsg) & 'o ser incorrecta.'
      ELSIF httpCode = 404
        errorMsg = CLIP(errorMsg) & '⚠️ ERROR 404: No encontrado<13,10>'
        errorMsg = CLIP(errorMsg) & 'La URL del Logic App no existe o cambió.'
      ELSIF httpCode = 500
        errorMsg = CLIP(errorMsg) & '⚠️ ERROR 500: Error en el servidor<13,10>'
        errorMsg = CLIP(errorMsg) & 'Azure Logic Apps tiene un problema interno.'
      ELSE
        errorMsg = CLIP(errorMsg) & '⚠️ Código HTTP inusual: ' & httpCode
      END
    ELSE
      errorMsg = CLIP(errorMsg) & '⚠️ No se generó archivo de respuesta'
    END
    
    MESSAGE(errorMsg, 'Resultado del Test', ICON:Asterisk)
  ELSIF res = 6
    errorMsg = CLIP(errorMsg) & '❌ ERROR 6: COULDNT_RESOLVE_HOST<13,10><13,10>'
    errorMsg = CLIP(errorMsg) & 'El Firewall sigue bloqueando la conexión.<13,10><13,10>'
    errorMsg = CLIP(errorMsg) & 'VERIFICA:<13,10>'
    errorMsg = CLIP(errorMsg) & '1. ¿Reactivaste el Firewall tras la prueba?<13,10>'
    errorMsg = CLIP(errorMsg) & '2. ¿Creaste la regla de firewall?<13,10>'
    errorMsg = CLIP(errorMsg) & '3. ¿Recompilaste el programa tras crear la regla?<13,10><13,10>'
    errorMsg = CLIP(errorMsg) & 'SOLUCIÓN:<13,10>'
    errorMsg = CLIP(errorMsg) & '- Desactiva el Firewall de nuevo temporalmente<13,10>'
    errorMsg = CLIP(errorMsg) & '- O crea/verifica la regla con:<13,10>'
    errorMsg = CLIP(errorMsg) & '  Get-NetFirewallRule -DisplayName "*Clarion*"'
    
    MESSAGE(errorMsg, 'Error de Firewall', ICON:Exclamation)
  ELSIF res = 7
    errorMsg = CLIP(errorMsg) & '❌ ERROR 7: COULDNT_CONNECT<13,10><13,10>'
    errorMsg = CLIP(errorMsg) & 'Se resolvió el DNS pero no se puede conectar.<13,10><13,10>'
    errorMsg = CLIP(errorMsg) & 'Posibles causas:<13,10>'
    errorMsg = CLIP(errorMsg) & '- Firewall bloqueando el puerto 443<13,10>'
    errorMsg = CLIP(errorMsg) & '- Proxy corporativo requiere configuración<13,10>'
    errorMsg = CLIP(errorMsg) & '- El servidor de Azure no responde'
    
    MESSAGE(errorMsg, 'Error de Conexión', ICON:Exclamation)
  ELSIF res = 28
    errorMsg = CLIP(errorMsg) & '❌ ERROR 28: TIMEOUT<13,10><13,10>'
    errorMsg = CLIP(errorMsg) & 'La conexión tardó demasiado.<13,10><13,10>'
    errorMsg = CLIP(errorMsg) & 'Posibles causas:<13,10>'
    errorMsg = CLIP(errorMsg) & '- Conexión a internet lenta<13,10>'
    errorMsg = CLIP(errorMsg) & '- Azure Logic Apps no responde<13,10>'
    errorMsg = CLIP(errorMsg) & '- Firewall causando demora'
    
    MESSAGE(errorMsg, 'Timeout', ICON:Exclamation)
  ELSIF res = 35 OR res = 51 OR res = 60
    errorMsg = CLIP(errorMsg) & '❌ ERROR SSL (' & res & ')<13,10><13,10>'
    errorMsg = CLIP(errorMsg) & curl.StrError(res) & '<13,10><13,10>'
    errorMsg = CLIP(errorMsg) & 'Problema con certificados SSL.<13,10><13,10>'
    errorMsg = CLIP(errorMsg) & 'Verifica que tengas las DLLs:<13,10>'
    errorMsg = CLIP(errorMsg) & '- libssl-1_1.dll<13,10>'
    errorMsg = CLIP(errorMsg) & '- libcrypto-1_1.dll'
    
    MESSAGE(errorMsg, 'Error SSL', ICON:Exclamation)
  ELSE
    errorMsg = CLIP(errorMsg) & '❌ ERROR ' & res & '<13,10><13,10>'
    errorMsg = CLIP(errorMsg) & curl.StrError(res) & '<13,10><13,10>'
    errorMsg = CLIP(errorMsg) & 'Código de error de libcurl: ' & res
    
    MESSAGE(errorMsg, 'Error', ICON:Exclamation)
  END
  
  curl.Cleanup()
  
  RETURN


!---------------------------------------------------------------------------
ReadFile                      PROCEDURE(STRING pFileName)

st                            StringTheory
Result                        STRING(32000)

  CODE
  Result = ''
  
  IF ~EXISTS(pFileName)
    RETURN Result
  END
  
  st.SetValue('')
  st.LoadFile(CLIP(pFileName))
  Result = CLIP(st.GetValue())
  
  RETURN Result
