-- SP para obtener supervisores unicos activos segun una agencia.
CREATE OR ALTER PROCEDURE [PWST].[SADS_Supervisores_ObtenerSupervisores]
(
    @agencia INT
)
AS
BEGIN
    SELECT
        Codigo,
        NUR,
        Grupo AS Zona
    FROM [PWST].[CATALOGOS_Supervisores]
    WHERE Agencia = @agencia
      AND Activo = 1
    ORDER BY Grupo;
END;
