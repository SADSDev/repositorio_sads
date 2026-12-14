CREATE OR ALTER PROCEDURE [PWST].[SADS_Usuarios_ActualizarRecursos]
(
    @usuario VARCHAR(50),
    @recursos VARCHAR(200)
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

    IF EXISTS
    (
        SELECT 1
        FROM PWST.Convertir_lista_a_tabla(@recursos, ',') AS L
        WHERE L.Valor LIKE '%[^0-9]%'
           OR LEN(L.Valor) > 10
           OR (LEN(L.Valor) = 10 AND L.Valor > '2147483647')
    )
    BEGIN
        RAISERROR('Los recursos deben ser identificadores enteros separados por comas.', 16, 1);
        RETURN;
    END;

    CREATE TABLE #RecursosSolicitados
    (
        RecursoId INT NOT NULL PRIMARY KEY
    );

    INSERT INTO #RecursosSolicitados (RecursoId)
    SELECT DISTINCT CONVERT(INT, L.Valor)
    FROM PWST.Convertir_lista_a_tabla(@recursos, ',') AS L;

    MERGE PWST.SEGURIDAD_UsuarioRecursos WITH (HOLDLOCK) AS T
    USING
    (
        SELECT
            @UsuarioAplicacionId AS UsuarioAplicacionId,
            R.RecursoId
        FROM #RecursosSolicitados AS R
    ) AS S
        ON T.UsuarioAplicacionId = S.UsuarioAplicacionId
       AND T.RecursoId = S.RecursoId
    WHEN NOT MATCHED BY TARGET THEN
        INSERT (UsuarioAplicacionId, RecursoId)
        VALUES (S.UsuarioAplicacionId, S.RecursoId)
    WHEN NOT MATCHED BY SOURCE
         AND T.UsuarioAplicacionId = @UsuarioAplicacionId THEN
        DELETE;
END;
GO
