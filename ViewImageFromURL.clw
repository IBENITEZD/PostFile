  PROGRAM

  PRAGMA('project(#compile libcurl.clw)')
  PRAGMA('project(#pragma link(libcurl.lib))')

  INCLUDE('libcurl.inc')

  MAP
    ViewImageWindow()
    DownloadAndShowImage(STRING pURL), BYTE
    DownloadImageWithAuth(STRING pURL, STRING pUser, STRING pPassword), BYTE
  END

GLO:ImageURL                  CSTRING(512)
GLO:TempImageFile             CSTRING(256)

  CODE
  ViewImageWindow()
  RETURN

!---------------------------------------------------------------------------
ViewImageWindow               PROCEDURE()

ImageURL                      CSTRING(512)
ImageUser                     CSTRING(64)
ImagePassword                 CSTRING(64)
UseAuth                       BYTE
StatusMsg                     STRING(256)

Window                        WINDOW('Visualizar Imagen desde URL HTTPS'),AT(,,650,600),CENTER,GRAY,SYSTEM,|
                                MAX,RESIZE
                                PANEL,AT(5,5,640,110),USE(?PanelTop),BEVEL(-1)
                                  PROMPT('URL de la Imagen (HTTPS):'),AT(15,15),USE(?PromptURL)
                                  ENTRY(@s255),AT(15,30,540,13),USE(ImageURL),REQ
                                  CHECK('Usar Autenticación'),AT(15,50),USE(UseAuth)
                                  PROMPT('Usuario:'),AT(15,70),USE(?PromptUser)
                                  ENTRY(@s63),AT(80,70,150,13),USE(ImageUser)
                                  PROMPT('Contraseña:'),AT(250,70),USE(?PromptPwd)
                                  ENTRY(@s63),AT(330,70,150,13),USE(ImagePassword),PASSWORD
                                  BUTTON('Cargar Imagen'),AT(510,85,120,25),USE(?BtnLoad),DEFAULT
                                PANEL,AT(5,120,640,440),USE(?PanelImage),BEVEL(-1),HVSCROLL
                                  IMAGE,AT(10,125,620,425),USE(?ImageControl),HVSCROLL
                                PANEL,AT(5,565,640,30),USE(?PanelStatus),BEVEL(-1)
                                  STRING(@s255),AT(10,570,620,20),USE(StatusMsg),LEFT
                              END

  CODE
  ! URL de ejemplo
  ImageURL = 'https://via.placeholder.com/600x400/0000FF/FFFFFF?text=Clarion+11'
  ImageUser = ''
  ImagePassword = ''
  UseAuth = 0
  StatusMsg = 'Listo. Ingrese una URL HTTPS de imagen y presione "Cargar Imagen"'
  
  OPEN(Window)
  
  ACCEPT
    CASE ACCEPTED()
    OF ?BtnLoad
      IF ~ImageURL
        MESSAGE('Debe ingresar una URL','Error',ICON:Exclamation)
        CYCLE
      END
      
      ! Verificar autenticación si está habilitada
      IF UseAuth
        IF ~CLIP(ImageUser) OR ~CLIP(ImagePassword)
          MESSAGE('Debe ingresar Usuario y Contraseña si la autenticación está habilitada','Error',ICON:Exclamation)
          CYCLE
        END
      END
      
      StatusMsg = 'Descargando imagen...'
      DISPLAY()
      
      ! Usar el método apropiado según se requiera autenticación o no
      IF UseAuth
        IF DownloadImageWithAuth(ImageURL, ImageUser, ImagePassword)
          ?ImageControl{PROP:Text} = CLIP(GLO:TempImageFile)
          StatusMsg = 'Imagen cargada exitosamente (con autenticación) desde: ' & CLIP(ImageURL)
        ELSE
          StatusMsg = 'Error al descargar la imagen. Verifique la URL y credenciales.'
        END
      ELSE
        IF DownloadAndShowImage(ImageURL)
          ?ImageControl{PROP:Text} = CLIP(GLO:TempImageFile)
          StatusMsg = 'Imagen cargada exitosamente desde: ' & CLIP(ImageURL)
        ELSE
          StatusMsg = 'Error al descargar la imagen. Verifique la URL.'
        END
      END
      DISPLAY()
      
    OF ?BtnClose
      BREAK
    END
    
    CASE EVENT()
    OF EVENT:CloseWindow
      BREAK
    END
  END
  
  CLOSE(Window)
  
  ! Limpiar archivo temporal
  IF GLO:TempImageFile AND EXISTS(GLO:TempImageFile)
    REMOVE(GLO:TempImageFile)
  END

!---------------------------------------------------------------------------
DownloadAndShowImage          PROCEDURE(STRING pURL)
!Descarga una imagen desde una URL HTTPS y la guarda en un archivo temporal
!Retorna: TRUE si fue exitoso, FALSE si hubo error

curl                          TCurlHttpClass
res                           CURLcode
tempPath                      CSTRING(256)
fileExt                       STRING(10)
success                       BYTE

  CODE
  success = FALSE
  
  ! Determinar extensión del archivo basado en la URL
  fileExt = '.jpg'  ! Por defecto JPG
  IF INSTRING('.png', LOWER(pURL), 1, 1)
    fileExt = '.png'
  ELSIF INSTRING('.gif', LOWER(pURL), 1, 1)
    fileExt = '.gif'
  ELSIF INSTRING('.bmp', LOWER(pURL), 1, 1)
    fileExt = '.bmp'
  ELSIF INSTRING('.jpeg', LOWER(pURL), 1, 1)
    fileExt = '.jpeg'
  END
  
  ! Crear nombre de archivo temporal en directorio TEMP
  tempPath = LONGPATH()  ! Obtiene directorio temporal de Windows
  IF ~tempPath
    tempPath = 'C:\TEMP\'
  END
  
  ! Asegurar que existe el directorio
  IF ~EXISTS(CLIP(tempPath))
    CREATEDIR(CLIP(tempPath))
  END
  
  ! Construir ruta completa del archivo temporal
  GLO:TempImageFile = CLIP(tempPath) & 'clarion_temp_image' & fileExt
  
  ! Inicializar libcurl
  curl.Init()
  
  ! Configurar HTTPS si es necesario
  IF UPPER(SUB(CLIP(pURL),1,5)) = 'HTTPS'
    res = curl.SetSSLVerifyHost(FALSE)
    IF res <> CURLE_OK
      MESSAGE('SetSSLVerifyHost falló: '& curl.StrError(res), 'Error SSL', ICON:Exclamation)
      curl.Cleanup()
      RETURN FALSE
    END
    
    res = curl.SetSSLVerifyPeer(FALSE)
    IF res <> CURLE_OK
      MESSAGE('SetSSLVerifyPeer falló: '& curl.StrError(res), 'Error SSL', ICON:Exclamation)
      curl.Cleanup()
      RETURN FALSE
    END
    
    res = curl.SetSSLVersion(CURL_SSLVERSION_DEFAULT)
    IF res <> CURLE_OK
      MESSAGE('SetSSLVersion falló: '& curl.StrError(res), 'Error SSL', ICON:Exclamation)
      curl.Cleanup()
      RETURN FALSE
    END
  END
  
  ! Configurar timeout (opcional)
  curl.SetOpt(CURLOPT_CONNECTTIMEOUT, 30)  ! 30 segundos
  curl.SetOpt(CURLOPT_TIMEOUT, 60)         ! 60 segundos
  
  ! Descargar la imagen usando ReadFile (más robusto que Get)
  res = curl.ReadFile(pURL, GLO:TempImageFile)
  
  IF res = CURLE_OK
    ! Verificar que el archivo descargado existe y tiene contenido
    IF EXISTS(GLO:TempImageFile)
      success = TRUE
    END
  ELSIF res = -1
    MESSAGE('No se pudo crear el archivo local: ' & CLIP(GLO:TempImageFile), 'Error de Archivo', ICON:Exclamation)
  ELSE
    MESSAGE('Error al descargar imagen: ' & curl.StrError(res) & |
            '<13,10><13,10>URL: ' & CLIP(pURL), 'Error libcurl', ICON:Exclamation)
  END
  
  curl.Cleanup()
  
  RETURN success

!---------------------------------------------------------------------------
DownloadImageWithAuth         PROCEDURE(STRING pURL, STRING pUser, STRING pPassword)
!Descarga una imagen desde una URL HTTPS con autenticación
!Parámetros:
!  pURL      - URL de la imagen
!  pUser     - Usuario (opcional, puede ser vacío)
!  pPassword - Contraseña (opcional, puede ser vacía)
!Retorna: TRUE si fue exitoso, FALSE si hubo error

curl                          TCurlHttpClass
res                           CURLcode
tempPath                      CSTRING(256)
fileExt                       STRING(10)
success                       BYTE

  CODE
  success = FALSE
  
  ! Determinar extensión del archivo basado en la URL
  fileExt = '.jpg'  ! Por defecto JPG
  IF INSTRING('.png', LOWER(pURL), 1, 1)
    fileExt = '.png'
  ELSIF INSTRING('.gif', LOWER(pURL), 1, 1)
    fileExt = '.gif'
  ELSIF INSTRING('.bmp', LOWER(pURL), 1, 1)
    fileExt = '.bmp'
  ELSIF INSTRING('.jpeg', LOWER(pURL), 1, 1)
    fileExt = '.jpeg'
  END
  
  ! Crear nombre de archivo temporal en directorio TEMP
  tempPath = LONGPATH()  ! Obtiene directorio temporal de Windows
  IF ~tempPath
    tempPath = 'C:\TEMP\'
  END
  
  ! Asegurar que existe el directorio
  IF ~EXISTS(CLIP(tempPath))
    CREATEDIR(CLIP(tempPath))
  END
  
  ! Construir ruta completa del archivo temporal
  GLO:TempImageFile = CLIP(tempPath) & 'clarion_temp_image' & fileExt
  
  ! Inicializar libcurl
  curl.Init()
  
  ! Configurar HTTPS si es necesario
  IF UPPER(SUB(CLIP(pURL),1,5)) = 'HTTPS'
    res = curl.SetSSLVerifyHost(FALSE)
    IF res <> CURLE_OK
      MESSAGE('SetSSLVerifyHost falló: '& curl.StrError(res), 'Error SSL', ICON:Exclamation)
      curl.Cleanup()
      RETURN FALSE
    END
    
    res = curl.SetSSLVerifyPeer(FALSE)
    IF res <> CURLE_OK
      MESSAGE('SetSSLVerifyPeer falló: '& curl.StrError(res), 'Error SSL', ICON:Exclamation)
      curl.Cleanup()
      RETURN FALSE
    END
    
    res = curl.SetSSLVersion(CURL_SSLVERSION_DEFAULT)
    IF res <> CURLE_OK
      MESSAGE('SetSSLVersion falló: '& curl.StrError(res), 'Error SSL', ICON:Exclamation)
      curl.Cleanup()
      RETURN FALSE
    END
  END
  
  ! Configurar Usuario y Contraseña si se proporcionan
  IF CLIP(pUser) AND CLIP(pPassword)
    res = curl.SetUserPwd(pUser, pPassword)
    IF res <> CURLE_OK
      MESSAGE('SetUserPwd falló: '& curl.StrError(res), 'Error de Autenticación', ICON:Exclamation)
      curl.Cleanup()
      RETURN FALSE
    END
  END
  
  ! Configurar timeout
  curl.SetOpt(CURLOPT_CONNECTTIMEOUT, 30)  ! 30 segundos
  curl.SetOpt(CURLOPT_TIMEOUT, 60)         ! 60 segundos
  
  ! Descargar la imagen usando ReadFile
  res = curl.ReadFile(pURL, GLO:TempImageFile)
  
  IF res = CURLE_OK
    ! Verificar que el archivo descargado existe y tiene contenido
    IF EXISTS(GLO:TempImageFile)
      success = TRUE
    END
  ELSIF res = -1
    MESSAGE('No se pudo crear el archivo local: ' & CLIP(GLO:TempImageFile), 'Error de Archivo', ICON:Exclamation)
  ELSE
    MESSAGE('Error al descargar imagen: ' & curl.StrError(res) & |
            '<13,10><13,10>URL: ' & CLIP(pURL), 'Error libcurl', ICON:Exclamation)
  END
  
  curl.Cleanup()
  
  RETURN success
