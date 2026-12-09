CREATE OR ALTER PROCEDURE PWST.SADS_ME_AltaME
(
    @agencia INT,
    @familia VARCHAR(250),
    @fechaInicioVigencia DATE
)
AS
BEGIN
    SET NOCOUNT ON;

    -- REVISIONES PRE-CARGA
    IF EXISTS
    (
        SELECT 1
        FROM PWST.CATALOGOS_Vigencias_ME
        WHERE Familia = @familia
          AND Agencia = @agencia
          AND Fin_Vigencia IS NULL
    )
    BEGIN
        RAISERROR('Esa marca estratégica aún está vigente.', 16, 1);
        RETURN;
    END;

    IF (EOMONTH(GETDATE()) < @fechaInicioVigencia)
    BEGIN
        RAISERROR('No puedes dar de alta una marca con fecha de mes futuro.', 16, 1);
        RETURN;
    END;

    -- CARGA DE ME
    INSERT INTO PWST.CATALOGOS_Vigencias_ME
    (
        Familia,
        Inicio_Vigencia,
        Fin_Vigencia,
        Agencia
    )
    VALUES
    (
        @familia,
        DATEFROMPARTS(YEAR(@fechaInicioVigencia),MONTH(@fechaInicioVigencia),1),
        NULL,
        @agencia
    );
END;
GO
