CREATE OR ALTER PROCEDURE PWST.CATALOGOS_ObtenerNURS
(
    @agencia INT=NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        NUR        
    FROM PWST.CATALOGOS_Vendedores
    WHERE
        (@agencia IS NULL OR Agencia = @agencia)
    ORDER BY NUR ASC;
END;
GO