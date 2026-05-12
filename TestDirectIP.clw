!---------------------------------------------------------------------------
! TEST CON IP DIRECTA - Bypass DNS
! Usa la IP directa en lugar del nombre de dominio para evitar problemas DNS
!---------------------------------------------------------------------------

  PRAGMA('project(#compile libcurl.clw)')
  PRAGMA('project(#pragma link(libcurl.lib))')

  INCLUDE('libcurl.inc'),ONCE
  INCLUDE('StringTheory.inc'),ONCE

  MAP
    TestDirectIP()
  END

  CODE
  TestDirectIP()
  RETURN

!---------------------------------------------------------------------------
TestDirectIP                  PROCEDURE()

curl                          TCurlHttpClass
res                           CURLcode
respfile                      STRING(256)
response                      STRING(4096)
httpCode                      LONG

  CODE
  
  MESSAGE('Este test usa la IP directa (199.89.55.140) en lugar del nombre del dominio' & '<13,10>' & |
          'para hacer bypass del problema DNS.<13,10><13,10>' & |
          'Presiona OK para probar...', 'Test con IP Directa', ICON:Asterisk)
  
  ! Inicializar curl
  curl.Init()
  
  ! Configurar SSL
  curl.SetSSLVerifyHost(FALSE)
  curl.SetSSLVerifyPeer(FALSE)
  curl.SetSSLVersion(CURL_SSLVERSION_DEFAULT)
  
  ! IMPORTANTE: Configurar el Host header para que el servidor sepa qué sitio servir
  curl.FreeHttpHeaders()
  curl.AddHttpHeader('Host: blobaz.doxaweb.app')
  curl.SetHttpHeaders()
  
  ! Configurar timeout
  curl.SetTimeout(10)
  
  ! Archivo de respuesta
  respfile = 'test_direct_ip.txt'
  
  ! ═══ USAR IP DIRECTA EN LUGAR DE NOMBRE DE DOMINIO ═══
  ! Esto hace bypass del DNS completamente
  res = curl.SendRequest('https://199.89.55.140/health', '', respfile)
  
  ! Evaluar resultado
  IF res = CURLE_OK
    httpCode = curl.GetResponseCode()
    
    IF EXISTS(respfile)
      response = ReadFile(respfile)
      
      MESSAGE('✅ ÉXITO CON IP DIRECTA!<13,10><13,10>' & |
              'Código HTTP: ' & httpCode & '<13,10>' & |
              'Respuesta: ' & CLIP(response) & '<13,10><13,10>' & |
              '💡 SOLUCIÓN ENCONTRADA:<13,10>' & |
              'Usa la IP directa en lugar del nombre de dominio<13,10>' & |
              'y agrega el header "Host" para especificar el dominio.<13,10><13,10>' & |
              'Ver código de ejemplo en este archivo.', |
              'Prueba Exitosa', ICON:Asterisk)
    ELSE
      MESSAGE('Conexión OK (HTTP ' & httpCode & ') pero no se creó archivo de respuesta', |
              'Éxito parcial', ICON:Exclamation)
    END
  ELSIF res = 6
    MESSAGE('❌ ERROR 6: COULDNT_RESOLVE_HOST<13,10><13,10>' & |
            '¡Esto NO DEBERÍA PASAR con IP directa!<13,10>' & |
            'Verifica que hayas copiado las DLLs correctas.<13,10><13,10>' & |
            'Necesitas:<13,10>' & |
            '- libcurl.dll<13,10>' & |
            '- libssl-1_1-x64.dll<13,10>' & |
            '- libcrypto-1_1-x64.dll', |
            'Error Inesperado', ICON:Exclamation)
  ELSIF res = 35 OR res = 60
    MESSAGE('❌ ERROR SSL (' & res & ')<13,10><13,10>' & |
            'Problema con certificado SSL.<13,10><13,10>' & |
            'Esto es normal al usar IP directa.<13,10>' & |
            'La configuración SetSSLVerifyHost(FALSE) debería solucionarlo.<13,10><13,10>' & |
            'Verifica que tengas las DLLs de OpenSSL correctas.', |
            'Error SSL', ICON:Exclamation)
  ELSE
    MESSAGE('❌ ERROR ' & res & '<13,10><13,10>' & |
            curl.StrError(res) & '<13,10><13,10>' & |
            'Prueba ejecutar como Administrador.', |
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
