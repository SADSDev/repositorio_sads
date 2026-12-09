-- ESTE SP CAMBIA RUTAS DE GRUPO EN EL CATALOGO DE VENDEDORES

CREATE OR ALTER PROCEDURE [PWST].[SADS_Supervisores_AgregarRutaSupervisor]
(
    @agencia INT,
    @zona VARCHAR(200),
    @Ruta VARCHAR(10)
)
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE PWST.CATALOGOS_Vendedores
    SET Grupo = @zona
    WHERE Ruta = @Ruta
    AND Agencia = @agencia;
END;
GO