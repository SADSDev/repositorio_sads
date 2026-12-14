CREATE OR ALTER PROCEDURE [PWST].[SADS_Usuarios_ConsultarUsuarios]
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @AplicacionId INT;
    SET @AplicacionId = 1;

    SELECT
        UA.UsuarioId,
        U.NombreUsuario,
        U.NombreCompleto,
        U.Activo
    FROM PWST.SEGURIDAD_UsuarioAplicacion AS UA
    LEFT JOIN PWST.SEGURIDAD_Usuarios AS U
        ON U.UsuarioId = UA.UsuarioId
    WHERE UA.AplicacionId = @AplicacionId
    ORDER BY U.NombreUsuario;
END;
GO
