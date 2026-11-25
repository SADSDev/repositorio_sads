CREATE OR ALTER PROCEDURE PWST.SADS_SegOper_PedidosAgencias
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

    pedidos_filtrado AS
    (
        SELECT *
        FROM
        (
            SELECT
                A.*,
                R.Agencia,
                R.CLO,
                R.Agrupador,
                ROW_NUMBER() OVER
                (
                    PARTITION BY A.Orden
                    ORDER BY A.Fecha DESC
                ) AS rn
            FROM PWST.POWERSTREET_Fullfillment_Pedidos_PMM A

            INNER JOIN Rutas R
                ON A.NUR = R.NUR

            WHERE
                A.Fecha >= @FechaInicioPeriodo
                AND A.Fecha <= @fecha
        ) X
        WHERE rn = 1
    ),

    resumen AS
    (
        SELECT
            Agrupador,

            COUNT(Orden) AS Asignados,

            SUM(
                CASE
                    WHEN Cantidad_Entrega > 0
                    THEN 1
                    ELSE 0
                END
            ) AS Entregados,

            SUM(
                CASE
                    WHEN Cantidad_Orden > Cantidad_Entrega
                        AND Cantidad_Entrega > 0
                    THEN 1
                    ELSE 0
                END
            ) AS Incompletos,

            SUM(
                CASE
                    WHEN Status_Entrega = 'PENDIENTE'
                    THEN 1
                    ELSE 0
                END
            ) AS Pendientes,

            SUM(
                CASE
                    WHEN Status_Entrega = 'RECHAZADO'
                    THEN 1
                    ELSE 0
                END
            ) AS Rechazados,

            CAST(
                AVG(Fillrate) / 100.0
                AS DECIMAL(10,4)
            ) AS Fillrate,

            CAST(
                SUM((Fullfillment / 100) * Cantidad_Orden)
                / NULLIF(SUM(Cantidad_Orden), 0)
                AS DECIMAL(10,4)
            ) AS Fullfillment

        FROM pedidos_filtrado

        GROUP BY
            Agrupador
    )

    SELECT
        Agrupador AS CLO,
        Asignados,
        Entregados,
        Incompletos,
        Pendientes,
        Rechazados,
        Fillrate,
        Fullfillment
    FROM resumen
    ORDER BY Agrupador;

END;
GO
