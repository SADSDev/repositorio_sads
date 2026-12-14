CREATE OR ALTER PROCEDURE [PWST].[SADS_Usuarios_ObtenerRecursos]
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
        R.RecursoId,
        R.Recurso,
        CASE
            WHEN UR.RecursoId IS NOT NULL THEN 1
            ELSE 0
        END AS Asignado
    FROM PWST.SEGURIDAD_Recursos AS R
    LEFT JOIN PWST.SEGURIDAD_UsuarioRecursos AS UR
        ON UR.RecursoId = R.RecursoId
        AND UR.UsuarioAplicacionId = @UsuarioAplicacionId
    WHERE R.AplicacionId = @AplicacionId
    ORDER BY R.Recurso;
END;
GO
