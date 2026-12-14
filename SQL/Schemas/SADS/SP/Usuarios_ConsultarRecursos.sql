CREATE OR ALTER PROCEDURE [PWST].[SADS_Usuarios_ConsultarRecursos]
AS
BEGIN
    SET NOCOUNT ON;

        SELECT
            RecursoId,
            Recurso
        FROM PWST.SEGURIDAD_Recursos;
END;
GO