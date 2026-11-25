CREATE OR ALTER PROCEDURE [PWST].[SADS_Clientes_TablaPedidos]  
@Cliente VARCHAR(300),  
@Inicio INT,  
@Fin INT,  
@Ainicio INT,  
@Afin INT  

AS 
BEGIN
SET NOCOUNT ON;
    
    DECLARE @FechaInicio DATE;
    DECLARE @FechaFin DATE;

    SELECT
        @FechaInicio = R.FechaInicio,
        @FechaFin = R.FechaFin
    FROM [PWST].[Clientes_ObtenerRangoFechas](@Inicio, @Fin, @Ainicio, @Afin) AS R;
    SELECT
        P.Fecha,
        P.Orden AS Orden,
        P.Status_Orden AS Estatus,
        CAST(P.Cantidad_Orden AS DECIMAL(10,3))  AS [Cantidad Orden],
        ISNULL(CAST(P.Cantidad_Entrega AS DECIMAL(10,3)), 0) AS [Cantidad Entrega],
        CAST(ROUND(P.Cantidad_Orden * (P.Fullfillment / 100.0), 3) AS DECIMAL(10,3))
            AS [Entregados Orden Original],
        CONCAT(
            CAST(ROUND(P.Fullfillment, 2) AS DECIMAL(10,2)),
            '%'
        ) AS Fullfillment
    FROM PWST.POWERSTREET_Fullfillment_Pedidos_PMM P
    WHERE Cliente = @Cliente
    AND Fecha BETWEEN @FechaInicio AND @FechaFin 
    ORDER BY P.Fecha DESC;
END