CREATE OR ALTER PROCEDURE [PWST].[SADS_Usuarios_AltaUsuario]
(
    @usuario VARCHAR(50),
    @contrasena VARCHAR(100),
    @nombreCompleto VARCHAR(150),
    @rolId INT,
    @agencia INT = NULL,
    @grupo VARCHAR(50) = NULL,
    @NUR VARCHAR(20) = NULL,
    @permisos VARCHAR(MAX),
    @recursos VARCHAR(MAX)
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @AplicacionId INT;
    SET @AplicacionId = 1;

    EXEC PWST.SEGURIDAD_AltaUsuario
        @usuario = @usuario,
        @contrasena = @contrasena,
        @nombreCompleto = @nombreCompleto,
        @AplicacionId = @AplicacionId,
        @rolId = @rolId,
        @agencia = @agencia,
        @grupo = @grupo,
        @NUR = @NUR,
        @permisos = @permisos,
        @recursos = @recursos;
END;
GO
