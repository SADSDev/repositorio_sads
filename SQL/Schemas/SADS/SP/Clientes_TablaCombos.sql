CREATE OR ALTER PROCEDURE [PWST].[SADS_Clientes_TablaCombos]  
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
        C.Fecha, 
        C.Codigo_Combo as FAP, 
        C.Descripcion_Combo as Descripcion, 
        C.Cantidad_Combos as Cantidad
    FROM PWST.POWERSTREET_Combos_Por_Cliente C  
    WHERE C.Codigo_Cliente = @Cliente    
    AND C.Fecha BETWEEN @FechaInicio AND @FechaFin    
    ORDER BY C.Fecha DESC;
END  
