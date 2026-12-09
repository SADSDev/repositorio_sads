--SP para obtener rutas disponibles para ser asignadas en algun sector (evaluable=0) 
  
CREATE OR ALTER PROCEDURE [PWST].[SADS_Supervisores_ObtenerRutasDisponibles]   
(
    @agencia INT
)
  
AS
BEGIN
SET NOCOUNT ON;  

SELECT 
Codigo, 
Ruta  
FROM [PWST].[CATALOGOS_Vendedores]  
WHERE Agencia = @agencia 
AND Grupo IS NULL 
ORDER BY Ruta;

END



