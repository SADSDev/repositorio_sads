CREATE OR ALTER PROCEDURE PWST.SADS_SegOper_DiasTrabajadosAgencias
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

    DECLARE @AgruparPorGrupo BIT =
        CASE
            WHEN @agencia IS NOT NULL
                 AND CHARINDEX(',', @agencia) = 0
            THEN 1
            ELSE 0
        END;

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
            R.Zona,
            CASE
                WHEN @AgruparPorGrupo = 1 THEN R.Zona
                ELSE R.CLO
            END AS Agrupador
        FROM PWST.SegOper_ObtenerRutas(@agencia, @zona, @ruta) R
        WHERE R.Evaluable = 1
           OR R.NUR = '1125632M29'
    ),

    dias_trabajados AS (
        SELECT
            c.Dias_Operativos,
            d.Agrupador,
            MIN(d.Dias_Trabajados) AS Dias_Trabajados
        FROM (
            SELECT
                i.NUR,
                r.Agencia,
                r.Agrupador,
                SUM(i.Dias_Trabajados) AS Dias_Trabajados
            FROM PWST.POWERSTREET_Seguimiento_Indicadores i
            INNER JOIN rutas r
                ON i.NUR = r.NUR
            WHERE i.Fecha BETWEEN @FechaInicioPeriodo AND @fecha
            GROUP BY
                i.NUR,
                r.Agencia,
                r.CLO,
                r.Agrupador
        ) d
        CROSS APPLY (
            SELECT
                CASE
                    WHEN d.NUR LIKE '%1125632%'
                    THEN SUM(CASE
                        WHEN C.Es_Habil = 1 AND C.Dia_Semana NOT IN (6,7)
                        THEN 1 ELSE 0
                    END)
                    ELSE SUM(CAST(C.Es_Habil AS INT))
                END AS Dias_Operativos
            FROM PWST.CATALOGOS_Calendario C
            WHERE C.Fecha BETWEEN @FechaInicioPeriodo AND @fecha
        ) c
        GROUP BY
            c.Dias_Operativos,
            d.Agrupador
    )

    SELECT
        Agrupador AS CLO,
        Dias_Operativos,
        Dias_Trabajados
    FROM dias_trabajados
    ORDER BY Agrupador ASC;

END;
GO
