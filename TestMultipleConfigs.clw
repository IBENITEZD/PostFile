!---------------------------------------------------------------------------
! TEST LIBCURL CON DIFERENTES CONFIGURACIONES
! Prueba múltiples configuraciones para identificar qué está fallando
!---------------------------------------------------------------------------

  PRAGMA('project(#compile libcurl.clw)')
  PRAGMA('project(#pragma link(libcurl.lib))')

  INCLUDE('libcurl.inc'),ONCE
  INCLUDE('StringTheory.inc'),ONCE

  MAP
    TestMultipleConfigs()
    TestConfig(STRING pDescription, BYTE pIPv4, BYTE pDNSCache, BYTE pSSLVerify),STRING
  END

  CODE
  TestMultipleConfigs()
  RETURN

!---------------------------------------------------------------------------
TestMultipleConfigs           PROCEDURE()

Window                        WINDOW('Test Múltiples Configuraciones Libcurl'),AT(,,900,700),CENTER,|
                                GRAY,SYSTEM,RESIZE
                                BUTTON('🔍 &EJECUTAR TODAS LAS PRUEBAS'),AT(250,10,400,30),USE(?BtnTest),|
                                  FONT(,12,,FONT:bold),DEFAULT
                                TEXT,AT(10,50,880,640),USE(?txtResults),VSCROLL,READONLY,|
                                  FONT('Consolas',8)
                              END

Results                       STRING(32000)

  CODE
  
  Results = '═══════════════════════════════════════════════════════════<13,10>' & |
            '  TEST MÚLTIPLES CONFIGURACIONES LIBCURL<13,10>' & |
            '═══════════════════════════════════════════════════════════<13,10><13,10>' & |
            'URL a probar: https://blobaz.doxaweb.app/health<13,10><13,10>' & |
            'Este test probará diferentes combinaciones de configuración<13,10>' & |
            'para identificar cuál funciona.<13,10><13,10>' & |
            'Presiona el botón "EJECUTAR TODAS LAS PRUEBAS"<13,10>'
  
  OPEN(Window)
  
  ACCEPT
    CASE ACCEPTED()
    OF ?BtnTest
      Results = '═══════════════════════════════════════════════════════════<13,10>' & |
                '  EJECUTANDO PRUEBAS...<13,10>' & |
                '═══════════════════════════════════════════════════════════<13,10><13,10>'
      
      DISPLAY(?txtResults)
      
      ! Test 1: Configuración estándar
      Results = CLIP(Results) & '📌 TEST 1: Configuración Estándar<13,10>'
      Results = CLIP(Results) & '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━<13,10>'
      Results = CLIP(Results) & TestConfig('Estándar', FALSE, TRUE, FALSE)
      Results = CLIP(Results) & '<13,10><13,10>'
      DISPLAY(?txtResults)
      
      ! Test 2: Forzar IPv4
      Results = CLIP(Results) & '📌 TEST 2: Forzando IPv4<13,10>'
      Results = CLIP(Results) & '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━<13,10>'
      Results = CLIP(Results) & TestConfig('IPv4 Forzado', TRUE, TRUE, FALSE)
      Results = CLIP(Results) & '<13,10><13,10>'
      DISPLAY(?txtResults)
      
      ! Test 3: Sin cache DNS
      Results = CLIP(Results) & '📌 TEST 3: Sin Cache DNS<13,10>'
      Results = CLIP(Results) & '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━<13,10>'
      Results = CLIP(Results) & TestConfig('Sin Cache DNS', FALSE, FALSE, FALSE)
      Results = CLIP(Results) & '<13,10><13,10>'
      DISPLAY(?txtResults)
      
      ! Test 4: IPv4 + Sin cache
      Results = CLIP(Results) & '📌 TEST 4: IPv4 + Sin Cache DNS<13,10>'
      Results = CLIP(Results) & '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━<13,10>'
      Results = CLIP(Results) & TestConfig('IPv4 + Sin Cache', TRUE, FALSE, FALSE)
      Results = CLIP(Results) & '<13,10><13,10>'
      DISPLAY(?txtResults)
      
      ! Test 5: Usar IP directa
      Results = CLIP(Results) & '📌 TEST 5: Usar IP Directa (199.89.55.140)<13,10>'
      Results = CLIP(Results) & '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━<13,10>'
      Results = CLIP(Results) & TestDirectIP()
      Results = CLIP(Results) & '<13,10><13,10>'
      DISPLAY(?txtResults)
      
      Results = CLIP(Results) & '═══════════════════════════════════════════════════════════<13,10>'
      Results = CLIP(Results) & '  PRUEBAS COMPLETADAS<13,10>'
      Results = CLIP(Results) & '═══════════════════════════════════════════════════════════<13,10>'
      
      DISPLAY(?txtResults)
      
      MESSAGE('Pruebas completadas. Revisa los resultados.', 'Finalizado', ICON:Asterisk)
    
    OF ?BtnClose
      POST(EVENT:CloseWindow)
    END
  END
  
  CLOSE(Window)
  RETURN


!---------------------------------------------------------------------------
TestConfig                    PROCEDURE(STRING pDescription, BYTE pIPv4, BYTE pDNSCache, BYTE pSSLVerify)

curl                          TCurlHttpClass
res                           CURLcode
respfile                      STRING(256)
response                      STRING(4096)
result                        STRING(2048)
httpCode                      LONG
url                           STRING(512)

  CODE
  url = 'https://blobaz.doxaweb.app/health'
  
  result = 'Config: ' & CLIP(pDescription) & '<13,10>'
  result = CLIP(result) & 'IPv4: ' & CHOOSE(pIPv4,'SÍ','NO') & ' | '
  result = CLIP(result) & 'DNS Cache: ' & CHOOSE(pDNSCache,'SÍ','NO') & ' | '
  result = CLIP(result) & 'SSL Verify: ' & CHOOSE(pSSLVerify,'SÍ','NO') & '<13,10>'
  
  curl.Init()
  
  ! Configurar SSL
  curl.SetSSLVerifyHost(pSSLVerify)
  curl.SetSSLVerifyPeer(pSSLVerify)
  curl.SetSSLVersion(CURL_SSLVERSION_DEFAULT)
  
  ! Configurar IPv4 si está activo
  IF pIPv4
    curl.SetIPResolve(CURL_IPRESOLVE_V4)
result = CLIP(result) & '  - Usando CURL_IPRESOLVE_V4<13,10>'
  END
  
  ! Nota: DNS cache no se puede desactivar en esta versión de libcurl
  
  curl.SetTimeout(10)
  
  respfile = 'test_' & CLIP(pDescription) & '.txt'
  
  res = curl.SendRequest(CLIP(url), '', respfile)
  
  IF res = CURLE_OK
    httpCode = curl.GetResponseCode()
    response = ReadFile(respfile)
    
    result = CLIP(result) & '✅ ÉXITO! HTTP ' & httpCode & '<13,10>'
    result = CLIP(result) & 'Respuesta: ' & CLIP(response)
  ELSE
    result = CLIP(result) & '❌ ERROR ' & res & ': ' & curl.StrError(res)
  END
  
  curl.Cleanup()
  
  RETURN CLIP(result)


!---------------------------------------------------------------------------
TestDirectIP                  PROCEDURE()

curl                          TCurlHttpClass
res                           CURLcode
respfile                      STRING(256)
response                      STRING(4096)
result                        STRING(2048)
httpCode                      LONG
url                           STRING(512)

  CODE
  url = 'https://199.89.55.140/health'
  
  result = 'Usando IP directa: 199.89.55.140<13,10>'
  result = CLIP(result) & 'Con Host header: blobaz.doxaweb.app<13,10>'
  
  curl.Init()
  
  curl.SetSSLVerifyHost(FALSE)
  curl.SetSSLVerifyPeer(FALSE)
  curl.SetSSLVersion(CURL_SSLVERSION_DEFAULT)
  
  ! Agregar Host header
  curl.FreeHttpHeaders()
  curl.AddHttpHeader('Host: blobaz.doxaweb.app')
  curl.SetHttpHeaders()
  
  curl.SetTimeout(10)
  
  respfile = 'test_direct_ip.txt'
  
  res = curl.SendRequest(CLIP(url), '', respfile)
  
  IF res = CURLE_OK
    httpCode = curl.GetResponseCode()
    response = ReadFile(respfile)
    
    result = CLIP(result) & '✅ ÉXITO! HTTP ' & httpCode & '<13,10>'
    result = CLIP(result) & 'Respuesta: ' & CLIP(response)
  ELSE
    result = CLIP(result) & '❌ ERROR ' & res & ': ' & curl.StrError(res)
  END
  
  curl.Cleanup()
  
  RETURN CLIP(result)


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
