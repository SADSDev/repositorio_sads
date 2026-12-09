--CAMBIA ESTADO DE COLUMNA GRUPO A NULL    
CREATE OR ALTER PROCEDURE [PWST].[SADS_Supervisores_EliminarRutaSupervisor]   
(
    @agencia INT,
    @zona  VARCHAR(200),  
    @Ruta  NVARCHAR(10)
)
      
  
AS  
SET NOCOUNT ON;  
  
UPDATE [PWST].[CATALOGOS_Vendedores]
SET   
    Grupo = NULL  
WHERE Ruta = @Ruta      
AND Grupo = @Zona
AND Agencia=@agencia  
  