CREATE OR ALTER PROCEDURE PWST.SADS_SegOper_DiasTrabajadosResumen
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

    DECLARE @IncluyeMty BIT =
        CASE
            WHEN @agencia IS NULL
            OR CHARINDEX(',8,', ',' + REPLACE(@agencia, ' ', '') + ',') > 0
            THEN 1
            ELSE 0
        END;

    DECLARE @SoloMty BIT =
        CASE
            WHEN LTRIM(RTRIM(@agencia)) = '8'
            THEN 1
            ELSE 0
        END;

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

    DiasPorRuta AS
    (
        SELECT
            I.NUR,
            SUM(I.Dias_Trabajados) AS Dias_Trabajados
        FROM PWST.POWERSTREET_Seguimiento_Indicadores I
        INNER JOIN Rutas R
            ON I.NUR = R.NUR
        WHERE I.Fecha BETWEEN @FechaInicioPeriodo AND @fecha
        GROUP BY I.NUR
    ),

    Calendarios AS
    (
        SELECT
            CASE
                WHEN @SoloMty = 1 THEN
                    SUM(CASE
                        WHEN Es_Habil = 1
                        AND Dia_Semana NOT IN (6,7)
                        THEN 1 ELSE 0
                    END)
                ELSE
                    SUM(CASE
                        WHEN Es_Habil = 1
                        THEN 1 ELSE 0
                    END)
            END AS Dias_Operativos,

            CASE
                WHEN @IncluyeMty = 1 AND @SoloMty = 0 THEN
                    SUM(CASE
                        WHEN Es_Habil = 1
                        AND Dia_Semana NOT IN (6,7)
                        THEN 1 ELSE 0
                    END)
                ELSE NULL
            END AS Dias_OperativosMty

        FROM PWST.CATALOGOS_Calendario
        WHERE Fecha BETWEEN @FechaInicioPeriodo AND @fecha
    ),

    Resumen AS
    (
        SELECT
            MIN(CASE
                WHEN D.NUR NOT LIKE '%1125632%'
                OR @SoloMty = 1
                THEN D.Dias_Trabajados
            END) AS Dias_Trabajados,

            CASE
                WHEN @IncluyeMty = 1 AND @SoloMty = 0
                THEN MIN(CASE
                    WHEN D.NUR LIKE '%1125632%'
                    THEN D.Dias_Trabajados
                END)
                ELSE NULL
            END AS Dias_TrabajadosMty
        FROM DiasPorRuta D
    )

    SELECT
        C.Dias_Operativos,
        R.Dias_Trabajados,
        C.Dias_OperativosMty,
        R.Dias_TrabajadosMty
    FROM Calendarios C
    CROSS JOIN Resumen R;

END;
GO