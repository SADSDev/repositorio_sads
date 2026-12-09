--Otiene sabana junto con datos del universo de clientes por cada

CREATE OR ALTER PROCEDURE PWST.SADS_Sabana_ObtenerSabana
(
    @agencia INT
)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        S.ClienteISMS AS Cliente,
        S.REEV,
        UX.Nombre,
        UX.NUR,
        CONCAT('R', SUBSTRING(UX.NUR, PATINDEX('%[A-Z]%', UX.NUR) + 1, LEN(UX.NUR))) AS Ruta,
        CASE
            WHEN UX.Frecuencia > 0 THEN CONCAT('PM0', UX.Frecuencia)
            ELSE 'ND'
        END AS Frecuencia,
        UX.Status,
        S.Tier,
        S.Custom,
        S.Gtplus,
        S.Credito,
        S.[Open],
        S.Ponderado,
        S.Visitable,
        S.Merch,
        UX.X,
        UX.Y,
        UX.Direccion
    FROM PWST.CATALOGOS_Sabana S
    LEFT JOIN PWST.POWERSTREET_Universo_Clientes UX
        ON S.ClienteISMS=UX.Codigo_GLN
    WHERE S.Agencia = @agencia;
END;
GO