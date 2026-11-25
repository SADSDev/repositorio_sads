CREATE OR ALTER PROCEDURE PWST.SADS_SegOper_TablaPedidos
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
    ),

    pedidos_filtrado AS
    (
        SELECT *
        FROM
        (
            SELECT
                A.*,
                R.CLO,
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

    tabla_pedidos AS
    (
        SELECT
            NUR,
            CLO,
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
                    WHEN Cantidad_Entrega < Cantidad_Orden
                    AND Cantidad_Entrega>0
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
                SUM((Fullfillment/100) * Cantidad_Orden)
                / NULLIF(SUM(Cantidad_Orden), 0)
                AS DECIMAL(10,4)
            ) AS Fullfillment
        FROM pedidos_filtrado
        GROUP BY
            NUR,
            CLO
    )

    SELECT *
    FROM tabla_pedidos
    ORDER BY NUR ASC;

END;
GO
