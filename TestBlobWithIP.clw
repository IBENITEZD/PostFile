!---------------------------------------------------------------------------
! SOLUCIÓN DEFINITIVA PARA ERROR 6: USAR IP DIRECTA EN BLOB STORAGE
! Este ejemplo muestra cómo usar IP directa en tu servicio de Blob Storage
!---------------------------------------------------------------------------

  PRAGMA('project(#compile libcurl.clw)')
  PRAGMA('project(#pragma link(libcurl.lib))')

  INCLUDE('libcurl.inc'),ONCE
  INCLUDE('StringTheory.inc'),ONCE

  MAP
    TestBlobWithIP()
  END

  CODE
  TestBlobWithIP()
  RETURN

!---------------------------------------------------------------------------
TestBlobWithIP                PROCEDURE()

curl                          TCurlHttpClass
res                           CURLcode
respfile                      STRING(256)
response                      STRING(4096)
httpCode                      LONG
url                           STRING(512)

  CODE
  
  MESSAGE('═══ SOLUCIÓN PARA ERROR 6 (DNS) ═══<13,10><13,10>' & |
          'Este test usa la IP directa de tu servicio Blob:<13,10>' & |
          '  blobaz.doxaweb.app → 199.89.55.140<13,10><13,10>' & |
          'Esto hace BYPASS completo del DNS.<13,10><13,10>' & |
          'Presiona OK para probar...', 'Test Blob con IP', ICON:Asterisk)
  
  ! Inicializar curl
  curl.Init()
  
  ! Configurar SSL (DEBE ser FALSE para usar IP directa)
  curl.SetSSLVerifyHost(FALSE)
  curl.SetSSLVerifyPeer(FALSE)
  curl.SetSSLVersion(CURL_SSLVERSION_DEFAULT)
  
  ! Forzar IPv4
  curl.SetIPResolve(CURL_IPRESOLVE_V4)
  
  ! IMPORTANTE: Agregar Host header para que el servidor sepa qué sitio servir
  curl.FreeHttpHeaders()
  curl.AddHttpHeader('Host: blobaz.doxaweb.app')
  curl.SetHttpHeaders()
  
  ! Configurar timeout
  curl.SetTimeout(10)
  
  ! Archivo de respuesta
  respfile = 'test_blob_ip.json'
  
  ! ═══════════════════════════════════════════════════════════════════
  ! USAR IP DIRECTA: 199.89.55.140 en lugar de blobaz.doxaweb.app
  ! ═══════════════════════════════════════════════════════════════════
  url = 'https://199.89.55.140/health'
  
  MESSAGE('Conectando a: ' & CLIP(url) & '<13,10>' & |
          'Con Host header: blobaz.doxaweb.app<13,10><13,10>' & |
          'Esperando respuesta...', 'Conectando', ICON:Asterisk)
  
  res = curl.SendRequest(CLIP(url), '', respfile)
  
  ! Evaluar resultado
  IF res = CURLE_OK
    httpCode = curl.GetResponseCode()
    
    IF EXISTS(respfile)
      response = ReadFile(respfile)
      
      MESSAGE('✅✅✅ ¡ÉXITO TOTAL! ✅✅✅<13,10><13,10>' & |
              'Código HTTP: ' & httpCode & '<13,10>' & |
              'Respuesta: ' & CLIP(response) & '<13,10><13,10>' & |
              '═══════════════════════════════════════<13,10>' & |
              '  SOLUCIÓN ENCONTRADA<13,10>' & |
              '═══════════════════════════════════════<13,10><13,10>' & |
              'Copia este código a tus programas:<13,10><13,10>' & |
              'curl.Init()<13,10>' & |
              'curl.SetSSLVerifyHost(FALSE)<13,10>' & |
              'curl.SetSSLVerifyPeer(FALSE)<13,10>' & |
              'curl.SetIPResolve(CURL_IPRESOLVE_V4)<13,10>' & |
              'curl.FreeHttpHeaders()<13,10>' & |
              'curl.AddHttpHeader(''Host: blobaz.doxaweb.app'')<13,10>' & |
              'curl.SetHttpHeaders()<13,10>' & |
              'url = ''https://199.89.55.140/tu-endpoint''<13,10>' & |
              'curl.SendRequest(url, jsonBody, respfile)', |
              '¡PROBLEMA RESUELTO!', ICON:Asterisk)
    ELSE
      MESSAGE('Conexión OK pero no se creó archivo de respuesta', 'Éxito parcial', ICON:Exclamation)
    END
  ELSIF res = 6
    MESSAGE('❌ TODAVÍA ERROR 6 CON IP DIRECTA<13,10><13,10>' & |
            'Esto indica que el problema NO es DNS.<13,10><13,10>' & |
            'Causas posibles:<13,10>' & |
            '1. DLLs de libcurl incorrectas o corruptas<13,10>' & |
            '2. Antivirus bloqueando TODAS las conexiones<13,10>' & |
            '3. Configuración de red muy restrictiva<13,10><13,10>' & |
            'ACCIONES:<13,10>' & |
            '1. Desactiva COMPLETAMENTE el antivirus<13,10>' & |
            '2. Verifica las DLLs en la carpeta del .exe:<13,10>' & |
            '   - libcurl.dll<13,10>' & |
            '   - libssl-1_1-x64.dll<13,10>' & |
            '   - libcrypto-1_1-x64.dll<13,10>' & |
            '3. Prueba en otra computadora', |
            'Error Persistente', ICON:Exclamation)
  ELSIF res = 35 OR res = 60 OR res = 51
    MESSAGE('❌ ERROR SSL (' & res & '): ' & curl.StrError(res) & '<13,10><13,10>' & |
            'El servidor rechazó la conexión SSL con IP directa.<13,10><13,10>' & |
            'Esto es NORMAL cuando usas IP en lugar de dominio.<13,10>' & |
            'SetSSLVerifyHost(FALSE) debería solucionarlo.<13,10><13,10>' & |
            '¿Tienes las DLLs de OpenSSL?<13,10>' & |
            '- libssl-1_1-x64.dll<13,10>' & |
            '- libcrypto-1_1-x64.dll', |
            'Error SSL', ICON:Exclamation)
  ELSE
    MESSAGE('❌ ERROR ' & res & '<13,10><13,10>' & |
            curl.StrError(res) & '<13,10><13,10>' & |
            'Ver documentación de libcurl para este código de error.', |
            'Error', ICON:Exclamation)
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
