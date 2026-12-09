CREATE OR ALTER PROCEDURE PWST.SADS_ME_TerminarVigencia
(
    @agencia INT,
    @familia VARCHAR(250),
    @fechaFinVigencia DATE
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @fechaInicioVigenciaMarca DATE;
    SELECT
        @fechaInicioVigenciaMarca = Inicio_Vigencia
    FROM PWST.CATALOGOS_Vigencias_ME
    WHERE Familia = @familia
    AND Agencia = @agencia
    AND Fin_Vigencia IS NULL;

    -- REVISIONES PRE-ELIMINACIÓN
    IF @fechaInicioVigenciaMarca IS NULL
    BEGIN
        RAISERROR('No existe una vigencia activa para esa marca y agencia.', 16, 1);
        RETURN;
    END;

    IF (
        @fechaFinVigencia <= @fechaInicioVigenciaMarca
        OR DATEDIFF(MONTH, @fechaInicioVigenciaMarca, @fechaFinVigencia) < 0
    )
    BEGIN
        RAISERROR('La vigencia de una marca debe ser mayor o igual a 1 mes.', 16, 1);
        RETURN;
    END;

    UPDATE PWST.CATALOGOS_Vigencias_ME
    SET Fin_Vigencia = EOMONTH(@fechaFinVigencia)
    WHERE Agencia = @agencia
      AND Familia = @familia
      AND Fin_Vigencia IS NULL;
END;
GO
