CREATE OR ALTER PROCEDURE [PWST].[SADS_Usuarios_ActualizarPermisos]
(
    @usuario VARCHAR(50),
    @permisos VARCHAR(200)
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @AplicacionId INT;
    DECLARE @UsuarioAplicacionId INT;

    SET @AplicacionId = 1;

    SELECT @UsuarioAplicacionId = UA.UsuarioAplicacionId
    FROM PWST.SEGURIDAD_Usuarios AS U
    INNER JOIN PWST.SEGURIDAD_UsuarioAplicacion AS UA
        ON UA.UsuarioId = U.UsuarioId
    WHERE U.NombreUsuario = @usuario
      AND UA.AplicacionId = @AplicacionId;

    IF @UsuarioAplicacionId IS NULL
    BEGIN
        RAISERROR('No existe el usuario o no esta registrado en la aplicacion solicitada.', 16, 1);
        RETURN;
    END;

    --Verificacion de lista en formato correcto de permisos
    IF EXISTS
    (
        SELECT 1
        FROM PWST.Convertir_lista_a_tabla(@permisos, ',') AS L
        WHERE L.Valor LIKE '%[^0-9]%'
           OR LEN(L.Valor) > 10
           OR (LEN(L.Valor) = 10 AND L.Valor > '2147483647')
    )
    BEGIN
        RAISERROR('Los permisos deben ser identificadores enteros separados por comas.', 16, 1);
        RETURN;
    END;

    CREATE TABLE #PermisosSolicitados
    (
        PermisoId INT NOT NULL PRIMARY KEY
    );

    INSERT INTO #PermisosSolicitados (PermisoId)
    SELECT DISTINCT CONVERT(INT, L.Valor)
    FROM PWST.Convertir_lista_a_tabla(@permisos, ',') AS L;

    MERGE PWST.SEGURIDAD_UsuarioPermisos WITH (HOLDLOCK) AS T
    USING
    (
        SELECT
            @UsuarioAplicacionId AS UsuarioAplicacionId,
            P.PermisoId
        FROM #PermisosSolicitados AS P
    ) AS S
        ON T.UsuarioAplicacionId = S.UsuarioAplicacionId
       AND T.PermisoId = S.PermisoId
    WHEN NOT MATCHED BY TARGET THEN
        INSERT (UsuarioAplicacionId, PermisoId)
        VALUES (S.UsuarioAplicacionId, S.PermisoId)
    WHEN NOT MATCHED BY SOURCE
         AND T.UsuarioAplicacionId = @UsuarioAplicacionId THEN
        DELETE;
END;
GO
