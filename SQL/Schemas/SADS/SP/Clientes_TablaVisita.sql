CREATE  OR ALTER PROCEDURE [PWST].[SADS_Clientes_TablaVisita]  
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
    [PWST].[DiaSemana](V.Fecha) as Dia,   
     V.Fecha,   
    FORMAT(V.HoraInicio, 'hh\:mm') AS Hora,  
    DATEDIFF(MINUTE,V.HoraInicio,V.HoraFinal ) AS Tiempo,   
    V.TipoInicio AS Apertura,
    V.PaquetesVendidos AS [Paquetes vendidos]  
  FROM PWST.POWERSTREET_PDV_PorAgencia V 
  WHERE Cliente = @Cliente  
  AND Fecha BETWEEN @FechaInicio AND @FechaFin    
  ORDER BY
      V.Fecha DESC,
      HoraInicio ASC;

END
