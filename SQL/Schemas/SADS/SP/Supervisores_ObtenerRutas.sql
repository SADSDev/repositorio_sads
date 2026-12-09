--sp para obtener supervisores unicos activos segun una agencia
CREATE OR ALTER PROCEDURE [PWST].[SADS_Supervisores_ObtenerRutas]   
(
    @agencia INT 
)
  
AS  
BEGIN  
   
  
 SELECT 
    NUR
 FROM [PWST].[CATALOGOS_Vendedores]  
 WHERE Agencia = @agencia    
 Order by NUR ;
   
  
END  