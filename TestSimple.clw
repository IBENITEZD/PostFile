!---------------------------------------------------------------------------
! TEST ULTRA SIMPLE - Mínimo código posible
!---------------------------------------------------------------------------

  PRAGMA('project(#compile libcurl.clw)')
  PRAGMA('project(#pragma link(libcurl.lib))')

  INCLUDE('libcurl.inc'),ONCE

  CODE
  TestSimple()
  RETURN

!---------------------------------------------------------------------------
TestSimple                    PROCEDURE()

curl                          TCurlHttpClass
res                           CURLcode
httpCode                      LONG

  CODE
  
  MESSAGE('Test ultra simple de conectividad.<13,10><13,10>' & |
          'Solo hará un GET a: https://blobaz.doxaweb.app/health<13,10><13,10>' & |
          'Presiona OK para continuar...', 'Test Simple', ICON:Asterisk)
  
  curl.Init()
  curl.SetSSLVerifyHost(FALSE)
  curl.SetSSLVerifyPeer(FALSE)
  curl.SetTimeout(15)
  
  ! Ejecutar GET simple
  res = curl.SendRequest('https://blobaz.doxaweb.app/health', '', 'test_simple.txt')
  
  !MESSAGE('DEBUG: res = ' & res, 'Debug', ICON:Asterisk)
  
  IF res = CURLE_OK
    httpCode = curl.GetResponseCode()
    
    MESSAGE('✅✅✅ ÉXITO! ✅✅✅<13,10><13,10>' & |
            'Código HTTP: ' & httpCode & '<13,10><13,10>' & |
            'La conexión funciona correctamente.<13,10>' & |
            'Verifica el archivo: test_simple.txt', |
            'Éxito', ICON:Asterisk)
  ELSIF res = 6
    MESSAGE('❌ ERROR 6: COULDNT_RESOLVE_HOST<13,10><13,10>' & |
            'No puede resolver: blobaz.doxaweb.app<13,10><13,10>' & |
            'PERO sabemos que PowerShell SÍ puede.<13,10>' & |
            'Esto es un problema de libcurl específico.<13,10><13,10>' & |
            'SOLUCIONES:<13,10>' & |
            '1. Reinicia la computadora (cache DNS)<13,10>' & |
            '2. Usa IP directa: 199.89.55.140<13,10>' & |
            '3. Reinstala las DLLs de libcurl', |
            'Error DNS en Libcurl', ICON:Exclamation)
  ELSIF res = 7
    MESSAGE('❌ ERROR 7: COULDNT_CONNECT<13,10><13,10>' & |
            curl.StrError(res) & '<13,10><13,10>' & |
            'DNS funciona pero no puede conectar.', |
            'Error de Conexión', ICON:Exclamation)
  ELSE
    MESSAGE('❌ ERROR ' & res & '<13,10><13,10>' & |
            curl.StrError(res) & '<13,10><13,10>' & |
            'Error inesperado de libcurl.', |
            'Error', ICON:Exclamation)
  END
  
  curl.Cleanup()
  
  RETURN
