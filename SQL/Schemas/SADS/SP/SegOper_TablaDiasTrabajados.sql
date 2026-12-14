CREATE OR ALTER PROCEDURE PWST.SADS_SegOper_TablaDiasTrabajados
(
    @fecha DATE,
    @agencia VARCHAR(200) = NULL,
    @zona VARCHAR(200) = NULL,
    @ruta VARCHAR(200) = NULL,
    @frecuencia INT
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @FechaInicioPeriodo DATE;

    SELECT
        @FechaInicioPeriodo = F.FechaInicioPeriodo
    FROM PWST.SegOper_ObtenerFechasProceso(@fecha, @frecuencia) AS F;

    ;WITH Rutas AS
    (
        SELECT DISTINCT
            R.NUR,
            R.Agencia,
            R.CLO,
            R.Zona
        FROM PWST.SegOper_ObtenerRutas(@agencia, @zona, @ruta) R
        WHERE R.Evaluable = 1
           OR R.NUR = '1125632M29'
    ),

    dias_trabajados AS
    (
        SELECT
            I.NUR,
            R.CLO,
            C.Dias_Operativos,
            SUM(I.Dias_Trabajados) AS Dias_Trabajados
        FROM PWST.POWERSTREET_Seguimiento_Indicadores I
        INNER JOIN Rutas R
            ON I.NUR = R.NUR
        CROSS APPLY
        (
            SELECT
                SUM(CAST(Cal.Es_Habil AS INT)) AS Dias_Operativos
            FROM PWST.CATALOGOS_Calendario Cal
            WHERE Cal.Fecha BETWEEN @FechaInicioPeriodo AND @fecha
            AND (
                I.NUR NOT LIKE '%1125632%'
                OR Cal.Dia_Semana NOT IN (6,7)
            )
        ) C
        WHERE I.Fecha BETWEEN @FechaInicioPeriodo AND @fecha
        GROUP BY
            I.NUR,
            R.CLO,
            C.Dias_Operativos
    )

    SELECT *
    FROM dias_trabajados
    ORDER BY NUR ASC;

END;
GO
