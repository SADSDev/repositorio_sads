--sp para obtener todas las rutas evaluables disponibles para cada supervisor
--dada una agencia
CREATE OR ALTER PROCEDURE [PWST].[SADS_Supervisores_ObtenerRutasSupervisor]   
(
    @agencia INT,
    @zona VARCHAR(200)
)
  
  
AS 
BEGIN 
SET NOCOUNT ON;  
  
SELECT 
    Codigo, 
    Ruta 
FROM [PWST].[CATALOGOS_Vendedores]     
WHERE Agencia=@agencia
AND Grupo=@zona;

END