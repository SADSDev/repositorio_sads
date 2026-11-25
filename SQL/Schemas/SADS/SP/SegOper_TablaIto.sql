CREATE OR ALTER PROCEDURE PWST.SADS_SegOper_TablaIto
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
            R.Zona AS Grupo,
            R.Agencia,
            R.CLO,
            R.Zona
        FROM PWST.SegOper_ObtenerRutas(@agencia, @zona, @ruta) R
        WHERE R.Evaluable = 1
    ),

    ito_filtrado AS
    (
        SELECT *
        FROM
        (
            SELECT
                A.*,
                R.CLO AS CLO_Ruta,
                R.Grupo AS Grupo_Ruta,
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
            Grupo_Ruta AS Grupo,
            CLO_Ruta AS CLO,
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
            Grupo_Ruta,
            CLO_Ruta,
            Fecha
    ),

    tabla_ito AS
    (
        SELECT
            NUR,
            Grupo,
            CLO,
            SUM(Visitas_Totales) AS Visitas_Totales,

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
            NUR,
            Grupo,
            CLO
    )

    SELECT *
    FROM tabla_ito
    ORDER BY NUR ASC;

END;
GO
