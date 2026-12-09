CREATE OR ALTER PROCEDURE PWST.SADS_ME_ObtenerMEVigentes
(
    @agencia INT
)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        Familia,
        Inicio_Vigencia as [Inicio de Vigencia]
    FROM PWST.CATALOGOS_Vigencias_ME
    WHERE Agencia=@agencia
    AND Fin_Vigencia IS NULL;

END