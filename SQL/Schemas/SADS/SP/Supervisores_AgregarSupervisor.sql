CREATE OR ALTER PROCEDURE [PWST].[SADS_Supervisores_AgregarSupervisor]
(
    @agencia INT,
    @NombreSup VARCHAR(250),
    @codigo VARCHAR(25),
    @NUR VARCHAR(25)
)
AS
BEGIN
    SET NOCOUNT ON;

    -- Normalizar nombre
    SET @NombreSup = LTRIM(RTRIM(@NombreSup));

    -- Validar que no exista el supervisor en la agencia
    IF EXISTS
    (
        SELECT 1
        FROM PWST.CATALOGOS_Supervisores
        WHERE Agencia = @agencia
          AND Grupo = @NombreSup
          AND Activo = 1
    )
    BEGIN
        THROW 50001, 'Ya existe ese supervisor en la agencia.', 1;
    END;

    -- Validar que el código no esté asociado a otro supervisor activo
    IF EXISTS
    (
        SELECT 1
        FROM PWST.CATALOGOS_Supervisores
        WHERE Codigo = @codigo
          AND Activo = 1
    )
    BEGIN
        THROW 50002, 'El código ya está asociado a un supervisor existente.', 1;
    END;

    -- Insertar supervisor
    INSERT INTO PWST.CATALOGOS_Supervisores
    (
        Codigo,
        NUR,
        Grupo,
        Agencia,
        FechaAlta,
        FechaModificacion,
        Activo
    )
    VALUES
    (
        @codigo,
        @NUR,
        @NombreSup,
        @agencia,
        GETDATE(),
        NULL,
        1
    );
END;
GO
  