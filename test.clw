!Selecionar la impresion del documento
   loc:ejec = 0
   if IMOV:TIPODOCU = 'OD' AND IMOV:NODOCUMENTO <> ''
      PopupText = '&Documento De Inventario|&Documento De Entrega Parcial|&Documento De Entrega Total|-|&Exit Program'
      EXECUTE((PopupText))
        !Salida de inventario 
        loc:ejec = 1    
        loc:ejec = 2    
        loc:ejec = 3 
      END
   ELSE
      loc:ejec = 1    
   END
  
   !Ejecutamos (como estaba)
   if loc:ejec = 1 
      GLO:PROCEDIMIENTO = GlobalErrors.GetProcedureName()
      if IMOV:ESTRANSITO = '1' then
         Loc:Execute = FnReportePorProcedimiento(GLO:PROCEDIMIENTO,'Salida_de_mercancia_transito')
         if Loc:Execute = 0
            setclipboard(clip(GLO:PROCEDIMIENTO)&'-->Salida_de_mercancia_transito')
            message('Sin procedimiento para impresion. '&clip(GLO:PROCEDIMIENTO)&'.','Salida_de_mercancia_transito',icon:hand)
         else
            ThisWindow.Update
            SELF.Run(Loc:Execute,ProcessRecord)
         end
      else
         Loc:Execute = FnReportePorProcedimiento(GLO:PROCEDIMIENTO,'Salida_de_mercancia')
         if Loc:Execute = 0
            setclipboard(clip(GLO:PROCEDIMIENTO)&'-->Salida_de_mercancia')
            message('Sin procedimiento para impresion. '&clip(GLO:PROCEDIMIENTO)&'.','Salida_de_mercancia',icon:hand)
         else
            ThisWindow.Update
            SELF.Run(Loc:Execute,ProcessRecord)
         end
      end
   End


   !Ejecutamos 
   if loc:ejec = 2 or  loc:ejec = 3 
      !Me ubico en el registro de venta
      clear(vnt:record)
      VNT:IDTRANSACCION = 'ORD'
      !Extraer la parte antes del guion si existe
      IF INSTRING('-', IMOV:NODOCUMENTO, 1, 1)
         VNT:NUMDOCUMENTO = SUB(IMOV:NODOCUMENTO, 1, INSTRING('-', IMOV:NODOCUMENTO, 1, 1) - 1)
      ELSE
         VNT:NUMDOCUMENTO = IMOV:NODOCUMENTO
      END
      IF ACCESS:VNT.FETCH(VNT:VNTNUMDOCUMENTO) = Level:Benign
         CLEAR(WD1:RECORD)
         LOC:SQL = 'select top 1 item, idtercero from vnte where idtransaccion  = <39>'&|
                     clip(VNT:IDTRANSACCION)&'<39> and numdocumento = <39>'&|
                     clip(VNT:NUMDOCUMENTO)&'<39> order by item desc'
         wd1{prop:sql} = clip(loc:Sql)
         loop
            next(wd1)
            if errorcode() then break.
         end
         it# = wd1:c1 + 0
         if it# = 0
             GlobalRequest = InsertRecord
             if FnValorVariableTTRCNV(VNT:IDTRANSACCION, VNT:CONCEPTO, 'MANEFORMRESUENTR') = '1'
                FormaREME2()
             Else
                FormaORDE()
             End
         else
             if wd1:c2 = vnt:idtercero
                clear(vnte:record)
                VNTE:IDTRANSACCION = VNT:IDTRANSACCION
                VNTE:NUMDOCUMENTO = VNT:NUMDOCUMENTO
                VNTE:ITEM = it#
                if access:vnte.fetch(VNTE:VNTENUMDOCUMENTO) = level:benign
                    GlobalRequest = ChangeRecord
                    if FnValorVariableTTRCNV(VNT:IDTRANSACCION, VNT:CONCEPTO, 'MANEFORMRESUENTR') = '1'
                       FormaREME2()
                    Else
                       FormaORDE()
                    End
                end
             else
                CLEAR(WD1:RECORD)
                loc:Sql = 'delete from vnte where idtransaccion  = <39>'&|
                          clip(VNT:IDTRANSACCION)&'<39> and numdocumento = <39>'&|
                          clip(VNT:NUMDOCUMENTO)&'<39>'
                wd1{prop:sql} = clip(loc:Sql)
                loop
                   next(wd1)
                   if errorcode() then break.
                end
                GlobalRequest = InsertRecord
                if FnValorVariableTTRCNV(VNT:IDTRANSACCION, VNT:CONCEPTO, 'MANEFORMRESUENTR') = '1'
                   FormaREME2()
                Else
                   FormaORDE()
                End
             end
        end     
      END        
     !Imprimir si aceptan la forma de entrega   
     IF GlobalResponse = 1
        case loc:ejec
        of 2
            Rpt_EntregaOrdenDespachoParcial(VNT:IDTRANSACCION, VNT:NUMDOCUMENTO)
        of 3 
            Rpt_EntregaOrdenDespachoTotal(VNT:IDTRANSACCION, VNT:NUMDOCUMENTO)
        END            
     end            
   End