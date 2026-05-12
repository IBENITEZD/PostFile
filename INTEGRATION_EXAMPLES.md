# 🔗 Integración de SendToWhatsApp en tu Sistema Existente

Guía de cómo integrar la funcionalidad de WhatsApp en tus aplicaciones Clarion existentes.

## 📦 Opción 1: Usar como Programa Externo

### Llamar desde otra aplicación Clarion

```clarion
! Desde tu sistema de facturación
BtnEnviarWhatsApp             ROUTINE
  RUN('SendToWhatsApp.exe')
```

### Con parámetros de línea de comandos (requiere modificación)

```clarion
! Pasar archivo como parámetro
cmdLine STRING(512)
cmdLine = 'SendToWhatsApp.exe "C:\Facturas\factura_12345.pdf"'
RUN(cmdLine)
```

## 📦 Opción 2: Copiar Procedimientos a tu Aplicación

### Paso 1: Copiar procedimientos necesarios

Desde `SendToWhatsApp.clw`, copiar estos procedimientos a tu aplicación:

```clarion
MAP
  SendToWhatsAppUltramsg(STRING pFileUrl, STRING pPhone, STRING pMessage, STRING pFileName), BYTE
  UploadToBlobStorage(STRING pFilePath, STRING pContainer, STRING pPath, STRING pIdTrans, STRING pNumDoc), STRING
  GetBlobReadUrl(STRING pJsonResponse), STRING
  ReadResponseFile(STRING pFileName), STRING
  GetMimeType(STRING pFileName), STRING
END

! Variables globales de configuración
GLO:UltramsgInstance          CSTRING(50)
GLO:UltramsgToken             CSTRING(100)
```

### Paso 2: Inicializar credenciales al inicio

```clarion
! En tu programa principal, al inicio:
INItializeWhatsAppConfig      PROCEDURE()
  CODE
  ! Leer de archivo INI o base de datos
  GLO:UltramsgInstance = 'instance12345'  ! Tu instance real
  GLO:UltramsgToken = 'tu_token_real'     ! Tu token real
```

### Paso 3: Integrar en tu módulo de facturación

```clarion
!---------------------------------------------------------------------------
! EJEMPLO: Módulo de Facturación
!---------------------------------------------------------------------------

GenerarYEnviarFactura         PROCEDURE(LONG pIdFactura, STRING pNumeroCliente)

! Variables locales
FacturaFile                   STRING(256)
ClientePhone                  STRING(20)
ClienteNombre                 STRING(100)
FacturaNumero                 STRING(50)
Mensaje                       STRING(500)
BlobUrl                       STRING(512)
Success                       BYTE

  CODE
  
  ! ═══════════════════════════════════════════════════════════════
  ! PASO 1: Generar el PDF de la factura
  ! ═══════════════════════════════════════════════════════════════
  
  FacturaFile = 'C:\Facturas\factura_' & CLIP(pNumeroCliente) & '.pdf'
  FacturaNumero = 'FAC-2026-' & FORMAT(pIdFactura, @n06)
  
  ! Tu código para generar PDF aquí
  ! GenerarPDFFactura(pIdFactura, FacturaFile)
  
  ! ═══════════════════════════════════════════════════════════════
  ! PASO 2: Obtener datos del cliente
  ! ═══════════════════════════════════════════════════════════════
  
  ! Obtener teléfono y nombre del cliente desde tu base de datos
  ClientePhone = GetClientePhone(pNumeroCliente)     ! Ej: '+573001234567'
  ClienteNombre = GetClienteNombre(pNumeroCliente)   ! Ej: 'Juan Pérez'
  
  IF ~ClientePhone
    MESSAGE('El cliente no tiene número de WhatsApp registrado','Advertencia',ICON:Exclamation)
    RETURN
  END
  
  ! ═══════════════════════════════════════════════════════════════
  ! PASO 3: Subir PDF a Azure Blob Storage
  ! ═══════════════════════════════════════════════════════════════
  
  BlobUrl = UploadToBlobStorage(FacturaFile, |
                                'facturas', |                    ! Container
                                'clientes/' & CLIP(pNumeroCliente), | ! Path
                                FacturaNumero, |                 ! IdTransaccion
                                pNumeroCliente)                  ! NumDocumento
  
  IF ~BlobUrl
    MESSAGE('Error al subir factura a Blob Storage','Error',ICON:Exclamation)
    RETURN
  END
  
  ! ═══════════════════════════════════════════════════════════════
  ! PASO 4: Construir mensaje personalizado
  ! ═══════════════════════════════════════════════════════════════
  
  Mensaje = 'Hola ' & CLIP(ClienteNombre) & ',<13,10><13,10>'
  Mensaje = CLIP(Mensaje) & 'Adjunto encontrarás tu factura ' & CLIP(FacturaNumero) & '.<13,10><13,10>'
  Mensaje = CLIP(Mensaje) & 'Total: $' & FORMAT(GetFacturaTotal(pIdFactura), @n$14.2) & '<13,10><13,10>'
  Mensaje = CLIP(Mensaje) & 'Gracias por tu compra.<13,10>'
  Mensaje = CLIP(Mensaje) & 'Equipo de Ventas'
  
  ! ═══════════════════════════════════════════════════════════════
  ! PASO 5: Enviar a WhatsApp
  ! ═══════════════════════════════════════════════════════════════
  
  Success = SendToWhatsAppUltramsg(BlobUrl, |
                                   ClientePhone, |
                                   Mensaje, |
                                   'factura_' & CLIP(FacturaNumero) & '.pdf')
  
  IF Success
    ! Actualizar base de datos: marcar como enviada
    ActualizarEstadoFactura(pIdFactura, 'ENVIADA_WHATSAPP')
    MESSAGE('Factura enviada exitosamente a WhatsApp!','Éxito',ICON:Asterisk)
  ELSE
    MESSAGE('Error al enviar factura a WhatsApp','Error',ICON:Exclamation)
  END


!---------------------------------------------------------------------------
! EJEMPLO: Agregar botón en ventana de facturas
!---------------------------------------------------------------------------

BrowserFacturas               PROCEDURE()

Window                        WINDOW('Facturas'),AT(,,800,600),CENTER,GRAY,SYSTEM
                                LIST,AT(10,10,780,500),USE(?BrowserList),FROM(FacturasQueue),|
                                  FORMAT('80L(2)|M~Número~@s20@60L(2)|M~Cliente~@s30@' & |
                                         '80R(2)|M~Total~@n$14.2@80L(2)|M~Estado~@s20@')
                                BUTTON('Generar PDF'),AT(10,520,100,30),USE(?BtnGenerar)
                                BUTTON('📱 Enviar WhatsApp'),AT(120,520,120,30),USE(?BtnWhatsApp),|
                                  FONT(,,COLOR:Blue)
                                BUTTON('Cerrar'),AT(690,520,100,30),USE(?BtnClose)
                              END

  CODE
  OPEN(Window)
  
  ACCEPT
    CASE ACCEPTED()
    
    OF ?BtnWhatsApp
      ! Obtener factura seleccionada
      GET(FacturasQueue, CHOICE(?BrowserList))
      IF ~ERRORCODE()
        ! Confirmar envío
        IF MESSAGE('¿Enviar factura ' & CLIP(FAC:Numero) & ' a WhatsApp?', |
                   'Confirmar', ICON:Question, BUTTON:Yes + BUTTON:No) = BUTTON:Yes
          
          ! Llamar al procedimiento de envío
          GenerarYEnviarFactura(FAC:Id, FAC:NumeroCliente)
        END
      ELSE
        MESSAGE('Debe seleccionar una factura','Advertencia',ICON:Exclamation)
      END
      
    OF ?BtnClose
      BREAK
    END
  END
  
  CLOSE(Window)


!---------------------------------------------------------------------------
! EJEMPLO: Envío masivo de facturas
!---------------------------------------------------------------------------

EnvioMasivoWhatsApp           PROCEDURE()

TotalEnviadas                 LONG
TotalErrores                  LONG
BlobUrl                       STRING(512)
Mensaje                       STRING(500)
Progress                      LONG

Window                        WINDOW('Envío Masivo WhatsApp'),AT(,,500,300),CENTER,GRAY,SYSTEM
                                PROMPT('Enviando facturas...'),AT(10,10),USE(?PromptStatus)
                                PROGRESS,AT(10,30,480,20),USE(?ProgressBar),RANGE(0,100)
                                STRING(@s80),AT(10,60,480,20),USE(StatusLine)
                                STRING(@n6),AT(10,90),USE(TotalEnviadas),RIGHT
                                PROMPT('facturas enviadas'),AT(70,90)
                                STRING(@n6),AT(10,110),USE(TotalErrores),RIGHT
                                PROMPT('errores'),AT(70,110)
                                BUTTON('Cancelar'),AT(210,250,80,30),USE(?BtnCancel)
                              END

  CODE
  TotalEnviadas = 0
  TotalErrores = 0
  
  ! Obtener facturas pendientes de envío
  OPEN(FacturasFile)
  SET(FAC:KeyEstado, FAC:KeyEstado)    ! Ordenar por estado
  
  ! Contar total para barra de progreso
  FacturasTotal# = RECORDS(FacturasFile)
  FacturasCount# = 0
  
  OPEN(Window)
  
  LOOP
    NEXT(FacturasFile)
    IF ERRORCODE() THEN BREAK.
    
    ! Solo facturas pendientes de envío
    IF FAC:Estado <> 'PENDIENTE_ENVIO' THEN CYCLE.
    
    FacturasCount# += 1
    Progress = (FacturasCount# * 100) / FacturasTotal#
    ?ProgressBar{PROP:Progress} = Progress
    
    StatusLine = 'Enviando factura ' & CLIP(FAC:Numero) & ' a ' & CLIP(FAC:ClienteNombre)
    DISPLAY()
    
    ! Verificar si hay cancelación
    ACCEPT
      CASE EVENT()
      OF EVENT:Accepted
        IF FIELD() = ?BtnCancel
          IF MESSAGE('¿Cancelar envío masivo?','Confirmar',ICON:Question,|
                     BUTTON:Yes+BUTTON:No) = BUTTON:Yes
            BREAK  ! Sale del LOOP
          END
        END
      END
    END
    
    ! Subir a blob
    BlobUrl = UploadToBlobStorage('C:\Facturas\' & CLIP(FAC:ArchivoPDF), |
                                  'facturas', |
                                  'masivo/' & FORMAT(TODAY(),@D10), |
                                  CLIP(FAC:Numero), |
                                  CLIP(FAC:NumeroCliente))
    
    IF BlobUrl
      ! Construir mensaje
      Mensaje = 'Hola ' & CLIP(FAC:ClienteNombre) & ', adjunto tu factura ' & |
                CLIP(FAC:Numero) & '. Total: $' & FORMAT(FAC:Total, @n$14.2)
      
      ! Enviar a WhatsApp
      IF SendToWhatsAppUltramsg(BlobUrl, FAC:ClientePhone, Mensaje, CLIP(FAC:ArchivoPDF))
        TotalEnviadas += 1
        FAC:Estado = 'ENVIADA_WHATSAPP'
        FAC:FechaEnvio = TODAY()
        FAC:HoraEnvio = CLOCK()
        PUT(FacturasFile)
      ELSE
        TotalErrores += 1
        FAC:Estado = 'ERROR_ENVIO'
        PUT(FacturasFile)
      END
    ELSE
      TotalErrores += 1
    END
    
    DISPLAY()
    
    ! Pequeña pausa para no saturar la API
    WAIT(100)  ! 1 segundo entre envíos
  END
  
  CLOSE(Window)
  CLOSE(FacturasFile)
  
  ! Resumen final
  MESSAGE('Proceso completado:<13,10><13,10>' & |
          'Enviadas: ' & TotalEnviadas & '<13,10>' & |
          'Errores: ' & TotalErrores, |
          'Envío Masivo', ICON:Asterisk)
```

## 📦 Opción 3: Clase Reutilizable

### Crear una clase WhatsAppSender

```clarion
!---------------------------------------------------------------------------
! WhatsAppSender - Clase para envío de archivos a WhatsApp
!---------------------------------------------------------------------------

WhatsAppSenderClass           CLASS,TYPE,MODULE('WhatsAppSender.CLW'),LINK('WhatsAppSender.CLW')

! Propiedades públicas
UltramsgInstance                STRING(50)
UltramsgToken                   STRING(100)
BlobServerUrl                   STRING(256)
LastError                       STRING(256)

! Métodos públicos
Init                            PROCEDURE()
SetCredentials                  PROCEDURE(STRING pInstance, STRING pToken)
SetBlobServer                   PROCEDURE(STRING pUrl)
SendFile                        PROCEDURE(STRING pFilePath, STRING pPhone, STRING pMessage), BYTE
SendFileFromBlob                PROCEDURE(STRING pBlobUrl, STRING pPhone, STRING pMessage), BYTE
GetLastError                    PROCEDURE(), STRING

! Métodos privados
UploadToBlob                    PROCEDURE(STRING pFilePath), STRING, PRIVATE
SendViaUltramsg                 PROCEDURE(STRING pUrl, STRING pPhone, STRING pMessage), BYTE, PRIVATE
                              END


! ═══ USO DE LA CLASE ═══

! En tu aplicación:
MAP
  MODULE('WhatsAppSender.CLW')
  END
END

WhatsApp                      &WhatsAppSenderClass

  CODE
  ! Inicializar
  WhatsApp &= NEW WhatsAppSenderClass
  WhatsApp.Init()
  WhatsApp.SetCredentials('instance12345', 'tu_token')
  WhatsApp.SetBlobServer('http://localhost:8085/upload?container=facturas&path=2026')
  
  ! Enviar archivo
  IF WhatsApp.SendFile('C:\Facturas\factura_123.pdf', '+573001234567', 'Su factura adjunta')
    MESSAGE('Enviado!','Éxito',ICON:Asterisk)
  ELSE
    MESSAGE('Error: ' & WhatsApp.GetLastError(),'Error',ICON:Exclamation)
  END
  
  DISPOSE(WhatsApp)
```

## 📦 Opción 4: DLL Externa (Avanzado)

Para sistemas muy grandes, considera crear una DLL:

```clarion
! WhatsAppSender.DLL
! Exponer funciones para uso desde múltiples aplicaciones

EXPORTS
  SendToWhatsApp                PROCEDURE(STRING pFile, STRING pPhone, STRING pMsg), LONG, DLL
  ConfigureCredentials          PROCEDURE(STRING pInstance, STRING pToken), DLL
  GetLastErrorMessage           PROCEDURE(), STRING, DLL
END
```

## 🎯 Mejores Prácticas

### 1. Almacenar credenciales de forma segura

```clarion
! NO hagas esto:
UltramsgToken = 'abc123...'  ! ❌ Hardcoded

! MEJOR: Leer de archivo INI cifrado
ReadEncryptedINI              PROCEDURE()
IniFile                       STRING(256)
Token                         STRING(100)
  CODE
  IniFile = 'C:\Config\whatsapp.ini'
  Token = GET_SETTING('Ultramsg', 'ApiToken', IniFile)
  Token = DecryptString(Token)  ! Función de cifrado personalizada
  RETURN Token

! O desde base de datos
GetWhatsAppConfig             PROCEDURE()
  CODE
  ConfigFile{PROP:SQL} = 'SELECT instance_id, api_token FROM configuracion WHERE app = ''WHATSAPP'''
  NEXT(ConfigFile)
  GLO:UltramsgInstance = CFG:InstanceId
  GLO:UltramsgToken = CFG:ApiToken
```

### 2. Log de envíos

```clarion
LogWhatsAppEnvio              PROCEDURE(STRING pFactura, STRING pPhone, BYTE pExito, STRING pError)
LogFile                       FILE,DRIVER('ASCII'),NAME('whatsapp_log.txt'),CREATE
Record                          RECORD
Line                              STRING(500)
                                END
                              END
  CODE
  OPEN(LogFile)
  ADD(LogFile, -1)  ! Agregar al final
  LogFile:Line = FORMAT(TODAY(),@D10) & ' ' & FORMAT(CLOCK(),@T4) & ' | ' & |
                 CLIP(pFactura) & ' | ' & CLIP(pPhone) & ' | ' & |
                 CHOOSE(pExito, 'EXITO', 'ERROR') & ' | ' & CLIP(pError)
  ADD(LogFile)
  CLOSE(LogFile)
```

### 3. Cola de reintentos

```clarion
! Para envíos que fallan, agregar a cola de reintentos
WhatsAppQueue                 QUEUE,PRE(WHQ)
Factura                         STRING(50)
Telefono                        STRING(20)
Mensaje                         STRING(500)
ArchivoBlob                     STRING(512)
Intentos                        BYTE
UltimoError                     STRING(256)
                              END

ProcesarColaReintentos        PROCEDURE()
  CODE
  LOOP
    GET(WhatsAppQueue, 1)
    IF ERRORCODE() THEN BREAK.
    
    IF WHQ:Intentos < 3
      IF SendToWhatsAppUltramsg(WHQ:ArchivoBlob, WHQ:Telefono, WHQ:Mensaje, 'documento.pdf')
        ! Éxito - eliminar de cola
        DELETE(WhatsAppQueue)
      ELSE
        ! Fallo - incrementar intentos
        WHQ:Intentos += 1
        WHQ:UltimoError = GLO:StatusMsg
        PUT(WhatsAppQueue)
      END
    ELSE
      ! Demasiados intentos - marcar como fallido definitivo
      DELETE(WhatsAppQueue)
      GuardarEnvioFallido(WHQ:Factura, WHQ:UltimoError)
    END
    
    WAIT(500)  ! 5 segundos entre reintentos
  END
```

## 📞 Integración con tu Base de Datos

```clarion
! Agregar campo de teléfono WhatsApp a tabla de clientes
Clientes                      FILE,DRIVER('MSSQL'),PRE(CLI)
Record                          RECORD
Id                                LONG
Nombre                            STRING(100)
Email                             STRING(100)
TelefonoWhatsApp                  STRING(20)      ! ← NUEVO CAMPO
WhatsAppActivo                    BYTE            ! ← NUEVO CAMPO
UltimoEnvioWhatsApp               LONG            ! ← Fecha último envío
                                END
                              END

! Procedimiento para validar número WhatsApp
ValidarNumeroWhatsApp         PROCEDURE(STRING pNumero)
  CODE
  ! Debe empezar con +
  IF SUB(CLIP(pNumero),1,1) <> '+'
    RETURN FALSE
  END
  
  ! Debe tener entre 10 y 15 dígitos
  IF LEN(CLIP(pNumero)) < 11 OR LEN(CLIP(pNumero)) > 16
    RETURN FALSE
  END
  
  ! Solo números después del +
  ! (implementar validación adicional según necesidad)
  
  RETURN TRUE
```

---

**🎓 Conclusión**

Elige la opción que mejor se adapte a tu arquitectura:
- **Opción 1:** Rápido y simple, pero menos integrado
- **Opción 2:** Máxima flexibilidad y control
- **Opción 3:** Código limpio y reutilizable
- **Opción 4:** Mejor para sistemas enterprise

¡Con cualquiera de estas opciones podrás enviar facturas, reportes, y documentos a WhatsApp directamente desde tus aplicaciones Clarion! 🚀
