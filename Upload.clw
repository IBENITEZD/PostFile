  PROGRAM


  PRAGMA('project(#compile libcurl.clw)')
  PRAGMA('project(#pragma link(libcurl.lib))')

  INCLUDE('libcurl.inc')

  MAP
  END

curl                          TCurlHttpClass
res                           CURLcode
url                           STRING(512)
infile                        STRING(256)
respfile                      STRING(256)
formcode                      CURLFORMcode
sslpeer                       BYTE

  CODE
  sslpeer = 0

  curl.Init()
  
  ! Desactivar verificación SSL para conexiones HTTPS
  curl.SetSSLVerifyPeer(sslpeer)
  
  ! URL con parámetros: container=desarrollo&path=CE/2026
  url = 'http://localhost:8085/upload?container=desarrollo&path=CE/2026'
  infile = 'C:\Aenviar\REPORTE.PDF'
  respfile = 'upload_response.txt'
  
  ! Agregar campo idtransaccion
  formcode = curl.FormAdd('idtransaccion', 'LAB')
  IF formcode <> CURL_FORMADD_OK
    MESSAGE('Error agregando idtransaccion: '& curl.StrFormAddError(formcode), 'Error Form', ICON:Exclamation)
    RETURN
  END
  
  ! Agregar campo numdocumento
  formcode = curl.FormAdd('numdocumento', '0100058495')
  IF formcode <> CURL_FORMADD_OK
    MESSAGE('Error agregando numdocumento: '& curl.StrFormAddError(formcode), 'Error Form', ICON:Exclamation)
    RETURN
  END
  
  ! Agregar campo file (archivo PDF)
  formcode = curl.FormAddFile('file', CLIP(infile), 'application/pdf')
  IF formcode <> CURL_FORMADD_OK
    MESSAGE('Error agregando archivo: '& curl.StrFormAddError(formcode), 'Error Form', ICON:Exclamation)
    RETURN
  END
  
  ! Ejecutar POST con formulario multipart
  res = curl.FormPost(url, respfile)
  
  IF res = CURLE_OK
    MESSAGE('Upload exitoso! Ver archivo '& CLIP(respfile) &' para detalles', 'Upload Complete', ICON:Asterisk)
  ELSE
    MESSAGE('Upload falló: '& curl.StrError(res), 'Error libcurl', ICON:Exclamation)
  END
  
  ! Limpiar formulario
  curl.FormFree()
