!---------------------------------------------------------------------------
! TEST DE CONECTIVIDAD LIBCURL - DIAGNÓSTICO
! Prueba diferentes configuraciones para identificar problemas de conexión
!---------------------------------------------------------------------------

  PRAGMA('project(#compile libcurl.clw)')
  PRAGMA('project(#pragma link(libcurl.lib))')

  INCLUDE('libcurl.inc'),ONCE
  INCLUDE('StringTheory.inc'),ONCE

  MAP
    TestConnectivity()
    TestUrl(STRING pUrl, STRING pDescription, BYTE pSSLVerify),STRING
    TestUrlWithIPv4(STRING pUrl, STRING pDescription),STRING
    CheckDLLs(),STRING
    ReadResponseFile(STRING pFileName),STRING
  END

  CODE
  TestConnectivity()
  RETURN

!---------------------------------------------------------------------------
TestConnectivity              PROCEDURE()

Window                        WINDOW('Test de Conectividad Libcurl'),AT(,,800,600),CENTER,|
                                GRAY,SYSTEM,RESIZE
                                BUTTON('🔍 &PROBAR CONEXIONES'),AT(250,10,300,30),USE(?BtnTest),|
                                  FONT(,12,,FONT:bold),DEFAULT
                                TEXT,AT(10,50,780,540),USE(?txtResults),VSCROLL,READONLY,|
                                  FONT('Consolas',9)
                              END

Results                       STRING(32000)

  CODE
  
  Results = '═══════════════════════════════════════════════════════════<13,10>' & |
            '  TEST DE CONECTIVIDAD LIBCURL - DIAGNÓSTICO<13,10>' & |
            '═══════════════════════════════════════════════════════════<13,10><13,10>' & |
            'Este test probará varias URLs con diferentes configuraciones<13,10>' & |
            'para identificar el problema de conexión.<13,10><13,10>' & |
            'Presiona el botón "PROBAR CONEXIONES" para iniciar...<13,10>'
  
  OPEN(Window)
  
  ACCEPT
    CASE ACCEPTED()
    OF ?BtnTest
      Results = '═══════════════════════════════════════════════════════════<13,10>' & |
                '  INICIANDO PRUEBAS DE CONECTIVIDAD...<13,10>' & |
                '═══════════════════════════════════════════════════════════<13,10><13,10>'
      
      DISPLAY(?txtResults)
      
      ! ═══ VERIFICAR DLLs PRIMERO ═══
      Results = CLIP(Results) & '📌 VERIFICACIÓN DE DLLs NECESARIAS<13,10>'
      Results = CLIP(Results) & '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━<13,10>'
      Results = CLIP(Results) & CheckDLLs()
      Results = CLIP(Results) & '<13,10><13,10>'
      DISPLAY(?txtResults)
      
      ! ═══ TEST 1: HTTP simple (sin SSL) ═══
      Results = CLIP(Results) & '📌 TEST 1: HTTP simple (sin SSL)<13,10>'
      Results = CLIP(Results) & '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━<13,10>'
      Results = CLIP(Results) & TestUrl('http://www.google.com', 'Google_HTTP', FALSE)
      Results = CLIP(Results) & '<13,10><13,10>'
      DISPLAY(?txtResults)
      
      ! ═══ TEST 2: HTTPS con verificación SSL desactivada ═══
      Results = CLIP(Results) & '📌 TEST 2: HTTPS sin verificar SSL<13,10>'
      Results = CLIP(Results) & '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━<13,10>'
      Results = CLIP(Results) & TestUrl('https://www.google.com', 'Google_HTTPS', FALSE)
      Results = CLIP(Results) & '<13,10><13,10>'
      DISPLAY(?txtResults)
      
      ! ═══ TEST 3: Tu servicio de Blob Storage ═══
      Results = CLIP(Results) & '📌 TEST 3: Tu servicio Blob Storage (Health Check)<13,10>'
      Results = CLIP(Results) & '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━<13,10>'
      Results = CLIP(Results) & TestUrl('https://blobaz.doxaweb.app/health', 'Blob_Health', FALSE)
      Results = CLIP(Results) & '<13,10><13,10>'
      DISPLAY(?txtResults)
      
      ! ═══ TEST 3b: Blob Storage forzando IPv4 ═══
      Results = CLIP(Results) & '📌 TEST 3b: Blob Storage (Forzando IPv4)<13,10>'
      Results = CLIP(Results) & '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━<13,10>'
      Results = CLIP(Results) & TestUrlWithIPv4('https://blobaz.doxaweb.app/health', 'Blob_IPv4')
      Results = CLIP(Results) & '<13,10><13,10>'
      DISPLAY(?txtResults)
      
      ! ═══ TEST 4: Azure Logic Apps ═══
      Results = CLIP(Results) & '📌 TEST 4: Azure Logic Apps (Email Service)<13,10>'
      Results = CLIP(Results) & '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━<13,10>'
      Results = CLIP(Results) & TestUrl('https://prod-16.northcentralus.logic.azure.com', 'Azure_LogicApps', FALSE)
      Results = CLIP(Results) & '<13,10><13,10>'
      DISPLAY(?txtResults)
      
      ! ═══ RESUMEN Y RECOMENDACIONES ═══
      Results = CLIP(Results) & '═══════════════════════════════════════════════════════════<13,10>'
      Results = CLIP(Results) & '  RECOMENDACIONES SEGÚN RESULTADOS:<13,10>'
      Results = CLIP(Results) & '═══════════════════════════════════════════════════════════<13,10><13,10>'
      
      Results = CLIP(Results) & '🔸 Si TODOS dan ERROR 6 (COULDNT_RESOLVE_HOST):<13,10>'
      Results = CLIP(Results) & '   → FIREWALL/ANTIVIRUS está bloqueando el .exe<13,10>'
      Results = CLIP(Results) & '   → Windows Defender bloquea conexiones DNS del programa<13,10>'
      Results = CLIP(Results) & '   → SOLUCIÓN INMEDIATA: Ejecutar como Administrador<13,10>'
      Results = CLIP(Results) & '   → SOLUCIÓN PERMANENTE: Agregar excepción en Windows Defender<13,10><13,10>'
      
      Results = CLIP(Results) & '🔸 PASOS PARA AGREGAR EXCEPCIÓN EN WINDOWS DEFENDER:<13,10>'
      Results = CLIP(Results) & '   1. Windows Seguridad → Protección antivirus y contra amenazas<13,10>'
      Results = CLIP(Results) & '   2. Administrar configuración → Exclusiones<13,10>'
      Results = CLIP(Results) & '   3. Agregar una exclusión → Carpeta<13,10>'
      Results = CLIP(Results) & '   4. Selecciona la carpeta de este ejecutable<13,10>'
      Results = CLIP(Results) & '   5. Reinicia el programa<13,10><13,10>'
      
      Results = CLIP(Results) & '🔸 Si HTTP funciona pero HTTPS falla:<13,10>'
      Results = CLIP(Results) & '   → Faltan DLLs de OpenSSL<13,10>'
      Results = CLIP(Results) & '   → Verifica la sección de DLLs arriba<13,10>'
      Results = CLIP(Results) & '   → Copia: libssl-1_1-x64.dll y libcrypto-1_1-x64.dll<13,10><13,10>'
      
      Results = CLIP(Results) & '🔸 Si Google funciona pero tu servicio no:<13,10>'
      Results = CLIP(Results) & '   → Problema específico con tu dominio/servidor<13,10>'
      Results = CLIP(Results) & '   → Verifica que el servicio esté activo desde navegador<13,10>'
      Results = CLIP(Results) & '   → Puede ser problema de certificado SSL del servidor<13,10><13,10>'
      
      Results = CLIP(Results) & '🔸 Si IPv4 forzado funciona:<13,10>'
      Results = CLIP(Results) & '   → Problema de dual-stack IPv4/IPv6<13,10>'
      Results = CLIP(Results) & '   → Agrega en tu código: curl.SetIPResolve(CURL_IPRESOLVE_V4)<13,10><13,10>'
      
      Results = CLIP(Results) & '🔸 CÓDIGO PARA USAR EN TUS PROGRAMAS (si IPv4 funciona):<13,10>'
      Results = CLIP(Results) & '   curl.Init()<13,10>'
      Results = CLIP(Results) & '   curl.SetIPResolve(CURL_IPRESOLVE_V4)  ! ← Agregar esta línea<13,10>'
      Results = CLIP(Results) & '   curl.SetSSLVerifyHost(FALSE)<13,10>'
      Results = CLIP(Results) & '   curl.SetSSLVerifyPeer(FALSE)<13,10><13,10>'
      
      Results = CLIP(Results) & '═══════════════════════════════════════════════════════════<13,10>'
      Results = CLIP(Results) & '  PRUEBAS COMPLETADAS<13,10>'
      Results = CLIP(Results) & '═══════════════════════════════════════════════════════════<13,10>'
      
      DISPLAY(?txtResults)
      
      MESSAGE('Pruebas completadas. Revisa los resultados.', 'Test Finalizado', ICON:Asterisk)
    
    OF ?BtnClose
      POST(EVENT:CloseWindow)
    END
  END
  
  CLOSE(Window)
  RETURN


!---------------------------------------------------------------------------
TestUrl                       PROCEDURE(STRING pUrl, STRING pDescription, BYTE pSSLVerify)
!Prueba conectividad a una URL específica
!Retorna: Mensaje con el resultado de la prueba

curl                          TCurlHttpClass
res                           CURLcode
respfile                      STRING(256)
response                      STRING(4096)
result                        STRING(2048)
httpCode                      LONG

  CODE
  result = 'Probando: ' & CLIP(pDescription) & '<13,10>'
  result = CLIP(result) & 'URL: ' & CLIP(pUrl) & '<13,10>'
  
  ! Inicializar curl
  curl.Init()
  
  ! Configurar SSL según parámetro
  curl.SetSSLVerifyHost(pSSLVerify)
  curl.SetSSLVerifyPeer(pSSLVerify)
  curl.SetSSLVersion(CURL_SSLVERSION_DEFAULT)
  
  ! Configurar timeout
  curl.SetTimeout(10)  ! 10 segundos timeout
  
  ! Archivo de respuesta
  respfile = 'test_' & CLIP(pDescription) & '.txt'
  
  ! Ejecutar GET
  res = curl.SendRequest(CLIP(pUrl), '', respfile)
  
  ! Evaluar resultado
  IF res = CURLE_OK
    httpCode = curl.GetResponseCode()
    response = ReadResponseFile(respfile)
    
    result = CLIP(result) & '✅ ÉXITO!<13,10>'
    result = CLIP(result) & 'Código HTTP: ' & httpCode & '<13,10>'
    result = CLIP(result) & 'Respuesta (primeros 200 caracteres):<13,10>'
    result = CLIP(result) & SUB(response, 1, 200) & '...<13,10>'
  ELSIF res = 6
    result = CLIP(result) & '❌ ERROR 6: COULDNT_RESOLVE_HOST<13,10>'
    result = CLIP(result) & 'No se puede resolver el nombre del servidor (problema DNS)<13,10>'
  ELSIF res = 7
    result = CLIP(result) & '❌ ERROR 7: COULDNT_CONNECT<13,10>'
    result = CLIP(result) & 'No se puede conectar al servidor (firewall?)<13,10>'
  ELSIF res = 28
    result = CLIP(result) & '❌ ERROR 28: TIMEOUT<13,10>'
    result = CLIP(result) & 'Tiempo de espera agotado (servidor no responde)<13,10>'
  ELSIF res = 35
    result = CLIP(result) & '❌ ERROR 35: SSL_CONNECT_ERROR<13,10>'
    result = CLIP(result) & 'Problema con el handshake SSL (faltan DLLs OpenSSL?)<13,10>'
  ELSIF res = 51
    result = CLIP(result) & '❌ ERROR 51: PEER_FAILED_VERIFICATION<13,10>'
    result = CLIP(result) & 'Certificado SSL no válido<13,10>'
  ELSIF res = 60
    result = CLIP(result) & '❌ ERROR 60: SSL_CACERT<13,10>'
    result = CLIP(result) & 'Problema con certificado CA (desactiva verificación SSL)<13,10>'
  ELSE
    result = CLIP(result) & '❌ ERROR ' & res & ': ' & curl.StrError(res) & '<13,10>'
  END
  
  curl.Cleanup()
  
  RETURN CLIP(result)


!---------------------------------------------------------------------------
TestUrlWithIPv4               PROCEDURE(STRING pUrl, STRING pDescription)
!Prueba conectividad forzando IPv4 (puede solucionar problemas de DNS en dual-stack)
!Retorna: Mensaje con el resultado de la prueba

curl                          TCurlHttpClass
res                           CURLcode
respfile                      STRING(256)
response                      STRING(4096)
result                        STRING(2048)
httpCode                      LONG

  CODE
  result = 'Probando: ' & CLIP(pDescription) & ' (Forzando IPv4)<13,10>'
  result = CLIP(result) & 'URL: ' & CLIP(pUrl) & '<13,10>'
  
  ! Inicializar curl
  curl.Init()
  
  ! Configurar SSL
  curl.SetSSLVerifyHost(FALSE)
  curl.SetSSLVerifyPeer(FALSE)
  curl.SetSSLVersion(CURL_SSLVERSION_DEFAULT)
  
  ! FORZAR IPv4 (esto puede solucionar problemas de DNS)
  curl.SetIPResolve(CURL_IPRESOLVE_V4)
  
  ! Configurar timeout
  curl.SetTimeout(10)
  
  ! Archivo de respuesta
  respfile = 'test_' & CLIP(pDescription) & '.txt'
  
  ! Ejecutar GET
  res = curl.SendRequest(CLIP(pUrl), '', respfile)
  
  ! Evaluar resultado
  IF res = CURLE_OK
    httpCode = curl.GetResponseCode()
    response = ReadResponseFile(respfile)
    
    result = CLIP(result) & '✅ ÉXITO CON IPv4!<13,10>'
    result = CLIP(result) & 'Código HTTP: ' & httpCode & '<13,10>'
    result = CLIP(result) & 'Respuesta (primeros 200 caracteres):<13,10>'
    result = CLIP(result) & SUB(response, 1, 200) & '...<13,10>'
    result = CLIP(result) & '<13,10>💡 SOLUCIÓN: Agrega curl.SetIPResolve(CURL_IPRESOLVE_V4) en tu código<13,10>'
  ELSIF res = 6
    result = CLIP(result) & '❌ ERROR 6: COULDNT_RESOLVE_HOST (incluso con IPv4 forzado)<13,10>'
    result = CLIP(result) & 'El problema NO es IPv6. Es bloqueo de firewall/antivirus.<13,10>'
  ELSE
    result = CLIP(result) & '❌ ERROR ' & res & ': ' & curl.StrError(res) & '<13,10>'
  END
  
  curl.Cleanup()
  
  RETURN CLIP(result)


!---------------------------------------------------------------------------
CheckDLLs                     PROCEDURE()
!Verifica la existencia de las DLLs necesarias en el directorio actual
!Retorna: Reporte de DLLs encontradas

result                        STRING(2048)
exePath                       STRING(512)
dllPath                       STRING(512)

  CODE
  ! Obtener directorio del ejecutable actual
  exePath = COMMAND(0)
  
  result = 'Directorio del ejecutable:<13,10>'
  result = CLIP(result) & CLIP(exePath) & '<13,10><13,10>'
  
  ! Verificar cada DLL necesaria
  result = CLIP(result) & 'Verificando DLLs necesarias:<13,10>'
  
  ! libcurl.dll
  dllPath = 'libcurl.dll'
  IF EXISTS(dllPath)
    result = CLIP(result) & '✅ libcurl.dll - ENCONTRADO<13,10>'
  ELSE
    result = CLIP(result) & '❌ libcurl.dll - NO ENCONTRADO<13,10>'
  END
  
  ! libssl (múltiples variantes posibles)
  IF EXISTS('libssl-1_1-x64.dll')
    result = CLIP(result) & '✅ libssl-1_1-x64.dll - ENCONTRADO<13,10>'
  ELSIF EXISTS('libssl-1_1.dll')
    result = CLIP(result) & '✅ libssl-1_1.dll - ENCONTRADO<13,10>'
  ELSIF EXISTS('ssleay32.dll')
    result = CLIP(result) & '⚠️ ssleay32.dll - ENCONTRADO (versión antigua)<13,10>'
  ELSE
    result = CLIP(result) & '❌ libssl-1_1-x64.dll - NO ENCONTRADO<13,10>'
  END
  
  ! libcrypto (múltiples variantes posibles)
  IF EXISTS('libcrypto-1_1-x64.dll')
    result = CLIP(result) & '✅ libcrypto-1_1-x64.dll - ENCONTRADO<13,10>'
  ELSIF EXISTS('libcrypto-1_1.dll')
    result = CLIP(result) & '✅ libcrypto-1_1.dll - ENCONTRADO<13,10>'
  ELSIF EXISTS('libeay32.dll')
    result = CLIP(result) & '⚠️ libeay32.dll - ENCONTRADO (versión antigua)<13,10>'
  ELSE
    result = CLIP(result) & '❌ libcrypto-1_1-x64.dll - NO ENCONTRADO<13,10>'
  END
  
  ! zlib1.dll
  IF EXISTS('zlib1.dll')
    result = CLIP(result) & '✅ zlib1.dll - ENCONTRADO<13,10>'
  ELSE
    result = CLIP(result) & '⚠️ zlib1.dll - NO ENCONTRADO (opcional)<13,10>'
  END
  
  result = CLIP(result) & '<13,10>'
  result = CLIP(result) & '💡 TIP: Si faltan DLLs, cópialas desde:<13,10>'
  result = CLIP(result) & '   C:\Clarion11\Accessory\libsrc\win\libcurl\<13,10>'
  
  RETURN CLIP(result)


!---------------------------------------------------------------------------
ReadResponseFile              PROCEDURE(STRING pFileName)
!Lee el contenido de un archivo de respuesta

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
