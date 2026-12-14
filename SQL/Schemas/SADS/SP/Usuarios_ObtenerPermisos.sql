CREATE OR ALTER PROCEDURE [PWST].[SADS_Usuarios_ObtenerPermisos]
(
    @usuario VARCHAR(50)
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @AplicacionId INT;
    DECLARE @UsuarioId INT;
    DECLARE @UsuarioAplicacionId INT;

    SET @AplicacionId = 1;

    SELECT @UsuarioId = U.UsuarioId
    FROM PWST.SEGURIDAD_Usuarios AS U
    WHERE U.NombreUsuario = @usuario;

    IF @UsuarioId IS NULL
    BEGIN
        RAISERROR('No existe el usuario indicado.', 16, 1);
        RETURN;
    END;

    SELECT @UsuarioAplicacionId = UA.UsuarioAplicacionId
    FROM PWST.SEGURIDAD_UsuarioAplicacion AS UA
    WHERE UA.UsuarioId = @UsuarioId
      AND UA.AplicacionId = @AplicacionId;

    IF @UsuarioAplicacionId IS NULL
    BEGIN
        RAISERROR('El usuario no esta registrado en la aplicacion solicitada.', 16, 1);
        RETURN;
    END;

    SELECT
        P.PermisoId,
        P.Permiso,
        CASE
            WHEN UP.PermisoId IS NOT NULL THEN 1
            ELSE 0
        END AS Asignado
    FROM PWST.SEGURIDAD_Permisos AS P
    LEFT JOIN PWST.SEGURIDAD_UsuarioPermisos AS UP
        ON UP.PermisoId = P.PermisoId
        AND UP.UsuarioAplicacionId = @UsuarioAplicacionId
    ORDER BY P.Permiso;
END;
GO

