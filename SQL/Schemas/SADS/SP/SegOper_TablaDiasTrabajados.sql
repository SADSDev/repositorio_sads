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
    -------------------------------------------------------
    -- Declaración de variables
    -------------------------------------------------------

    DECLARE @FechaInicioPeriodo DATE;

    SELECT
        @FechaInicioPeriodo = F.FechaInicioPeriodo
    FROM PWST.SegOper_ObtenerFechasProceso(@fecha, @frecuencia) AS F;

    -------------------------------------------------------
    -- Proceso
    -------------------------------------------------------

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

    dias_trabajados AS (
        SELECT
            i.NUR,
            r.CLO,
            c.Dias_Operativos,
            SUM(i.Dias_Trabajados) AS Dias_Trabajados
        FROM PWST.POWERSTREET_Seguimiento_Indicadores i
        INNER JOIN rutas r
            ON i.NUR = r.NUR
        CROSS JOIN (
            SELECT SUM(CAST(Es_Habil AS int)) AS Dias_Operativos
            FROM PWST.CATALOGOS_Calendario
            WHERE Fecha BETWEEN @FechaInicioPeriodo AND @fecha
        ) c
        WHERE i.Fecha BETWEEN @FechaInicioPeriodo AND @fecha
        GROUP BY
            i.NUR,
            r.CLO,
            c.Dias_Operativos
    )

    SELECT*FROM dias_trabajados
    ORDER BY NUR ASC;

END;
GO
