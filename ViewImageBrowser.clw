  PROGRAM

  MAP
    ViewImageBrowserWindow()
  END

  CODE
  ViewImageBrowserWindow()
  RETURN

!---------------------------------------------------------------------------
ViewImageBrowserWindow        PROCEDURE()
!Visualiza una imagen desde URL HTTPS usando Microsoft Web Browser Control
!No requiere descargar el archivo - muestra directamente desde la URL

ImageURL                      CSTRING(512)
StatusMsg                     STRING(256)

Window                        WINDOW('Ver Imagen - Web Browser'),AT(,,700,600),CENTER,GRAY,SYSTEM,|
                                MAX,RESIZE
                                PANEL,AT(5,5,690,60),USE(?PanelTop),BEVEL(-1)
                                  PROMPT('URL de la Imagen (HTTPS):'),AT(15,15),USE(?PromptURL)
                                  ENTRY(@s255),AT(15,30,570,13),USE(ImageURL),REQ
                                  BUTTON('Cargar'),AT(590,30,95,25),USE(?BtnLoad),DEFAULT
                                PANEL,AT(5,70,690,490),USE(?PanelBrowser),BEVEL(-1)
                                  OLE,AT(10,75,680,480),USE(?WebBrowser),CREATE('Shell.Explorer.2'),HVSCROLL
                                PANEL,AT(5,565,690,30),USE(?PanelStatus),BEVEL(-1)
                                  STRING(@s255),AT(10,570,670,20),USE(StatusMsg),LEFT
                              END

  CODE
  ! URL de ejemplo de imagen HTTPS
  ImageURL = 'https://clarionsharp.com/images/clarion-logo.png'
  StatusMsg = 'Listo. Ingrese una URL HTTPS de imagen y presione "Cargar"'
  
  OPEN(Window)
  
  ! Inicializar el control Web Browser
  ?WebBrowser{PROP:DoVerb, 1} = 0
  
  ACCEPT
    CASE ACCEPTED()
    OF ?BtnLoad
      IF ~ImageURL
        MESSAGE('Debe ingresar una URL','Error',ICON:Exclamation)
        CYCLE
      END
      
      StatusMsg = 'Cargando imagen desde: ' & CLIP(ImageURL)
      DISPLAY()
      
      ! Navegar a la URL de la imagen
      ?WebBrowser{PROP:DoMethod, 'Navigate', CLIP(ImageURL)}
      
      StatusMsg = 'Imagen cargada desde: ' & CLIP(ImageURL)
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
