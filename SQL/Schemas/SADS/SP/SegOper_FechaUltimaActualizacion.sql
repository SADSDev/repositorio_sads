CREATE OR ALTER PROCEDURE PWST.SADS_FechaUltimaActualizacion

AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        MAX(FechaCarga) AS [Última actualización]
    FROM PWST.POWERSTREET_Encuestas_Supervisores;
END