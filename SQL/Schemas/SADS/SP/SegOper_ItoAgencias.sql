CREATE OR ALTER PROCEDURE PWST.SADS_SegOper_ItoAgencias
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
    ),

    ito_filtrado AS
    (
        SELECT *
        FROM
        (
            SELECT
                A.NUR,
                A.Fecha,
                A.Cliente,
                A.Apertura,
                A.Vendedor,
                A.Visitas_Totales,
                A.Visitas_Geocerca,
                A.Visitas_Unicas_ITO,
                R.Agrupador AS CLO,
                ROW_NUMBER() OVER
                (
                    PARTITION BY
                        A.NUR,
                        A.Fecha,
                        A.Cliente,
                        A.Apertura
                    ORDER BY A.Fecha
                ) AS rn
            FROM PWST.POWERSTREET_ITO_Detallado A

            INNER JOIN Rutas R
                ON A.NUR = R.NUR

            WHERE
                A.Vendedor NOT LIKE '%Supervisor%'
                AND A.Vendedor NOT LIKE '%CENSADOR PENDIENTE DE CONFIGURACION%'
                AND A.Vendedor NOT LIKE '%VENDEDOR MOSTRADOR%'
                AND A.Vendedor NOT LIKE '%Ruta Espejo%'
                AND A.Fecha >= @FechaInicioPeriodo
                AND A.Fecha <= @fecha
        ) X
        WHERE rn = 1
    ),

    ito_por_dia AS
    (
        SELECT
            NUR,
            CLO,
            Fecha,
            MAX(Visitas_Totales) AS Visitas_Totales,
            MAX(Visitas_Geocerca) AS Visitas_Geocerca,
            MAX(Visitas_Unicas_ITO) AS Visitas_Ito,
            SUM(
                CASE
                    WHEN Apertura = 'GPS'
                    THEN 1
                    ELSE 0
                END
            ) AS Aperturas_GPS
        FROM ito_filtrado
        GROUP BY
            NUR,
            CLO,
            Fecha
    ),

    resumen AS
    (
        SELECT
            CLO,

            CAST(
                SUM(Visitas_Geocerca) * 1.0
                / NULLIF(SUM(Visitas_Totales), 0)
                AS DECIMAL(10,4)
            ) AS Geocerca,

            CAST(
                SUM(Visitas_Ito) * 1.0
                / NULLIF(SUM(Visitas_Totales), 0)
                AS DECIMAL(10,4)
            ) AS Apego_ITO,

            CAST(
                SUM(Aperturas_GPS) * 1.0
                / NULLIF(SUM(Visitas_Totales), 0)
                AS DECIMAL(10,4)
            ) AS GPS

        FROM ito_por_dia
        GROUP BY
            CLO
    )

    SELECT *
    FROM resumen
    ORDER BY CLO;

END;
GO
