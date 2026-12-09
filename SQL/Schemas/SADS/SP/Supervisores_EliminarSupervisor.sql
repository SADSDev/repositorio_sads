-- Pasa de activo (1) a inactivo (0) a un supervisor y a sus
--rutas asignadas en ese momento

CREATE OR ALTER PROCEDURE [PWST].[SADS_Supervisores_EliminarSupervisor]
(
    @agencia INT,
    @codigo VARCHAR(10),
    @NUR VARCHAR(20),
    @zona VARCHAR(200)
)
AS
BEGIN
    SET NOCOUNT ON;

    --CAMBIAR ESTATUS DEL SUPERVISOR
    UPDATE PWST.CATALOGOS_Supervisores
    SET
        Activo = 0,
        FechaModificacion = GETDATE()
    WHERE Agencia = @agencia
      AND Codigo = @codigo
      AND NUR = @NUR
      AND Grupo = @zona
      AND Activo = 1

    --BORRAR EL SUPERVISOR AL QUE PERTENECEIAN ESAS RUTAS
    UPDATE PWST.CATALOGOS_Vendedores
    SET
        Grupo = NULL
    WHERE Agencia = @agencia
      AND Grupo = @zona;

END;
GO
  
  