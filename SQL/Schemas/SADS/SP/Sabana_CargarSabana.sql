CREATE OR ALTER PROCEDURE PWST.SADS_Sabana_CargarSabana
(
    @agencia INT,
    @sabana [PWST].[SabanaInstancia] READONLY
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @FechaProceso DATETIME;
    SET @FechaProceso = GETDATE();

    BEGIN TRY
        IF @agencia IS NULL
        BEGIN
            RAISERROR('La agencia es obligatoria.', 16, 1);
        END;

        -- Solo se procesa la parte de la sabana correspondiente a la agencia.
        SELECT
            UX.Agencia,
            CASE
                WHEN LEN(LTRIM(RTRIM(S.ClienteISMS))) < 10
                    THEN REPLICATE('0', 10 - LEN(LTRIM(RTRIM(S.ClienteISMS))))
                        + LTRIM(RTRIM(S.ClienteISMS))
                ELSE LTRIM(RTRIM(S.ClienteISMS))
            END AS ClienteISMS,
            S.REEV,
            S.Tier,
            S.Custom,
            S.Gtplus,
            S.Credito,
            S.[Open],
            S.Ponderado,
            S.Visitable,
            S.Merch
        INTO #sabana
        FROM @sabana S
        INNER JOIN PWST.POWERSTREET_Universo_Clientes UX
            ON
                CASE
                    WHEN LEN(LTRIM(RTRIM(S.ClienteISMS))) < 10
                        THEN REPLICATE('0', 10 - LEN(LTRIM(RTRIM(S.ClienteISMS))))
                            + LTRIM(RTRIM(S.ClienteISMS))
                    ELSE LTRIM(RTRIM(S.ClienteISMS))
                END = UX.Codigo_GLN
        WHERE UX.Agencia = @agencia;

        IF NOT EXISTS (SELECT 1 FROM #sabana)
        BEGIN
            RAISERROR('La sabana recibida no contiene registros para la agencia indicada.', 16, 1);
        END;

        IF EXISTS
        (
            SELECT 1
            FROM #sabana
            WHERE ClienteISMS IS NULL
               OR ClienteISMS = ''
        )
        BEGIN
            RAISERROR('Existen registros con ClienteISMS vacio.', 16, 1);
        END;

        IF EXISTS
        (
            SELECT ClienteISMS
            FROM #sabana
            GROUP BY ClienteISMS
            HAVING COUNT(*) > 1
        )
        BEGIN
            RAISERROR('La sabana contiene ClienteISMS duplicados para la agencia indicada.', 16, 1);
        END;

        BEGIN TRANSACTION;

        MERGE PWST.CATALOGOS_Sabana WITH (HOLDLOCK) AS T
        USING #sabana AS S
            ON T.Agencia = S.Agencia
           AND T.ClienteISMS = S.ClienteISMS
        WHEN MATCHED THEN
            UPDATE SET
                T.REEV = S.REEV,
                T.Tier = S.Tier,
                T.Custom = S.Custom,
                T.Gtplus = S.Gtplus,
                T.Credito = S.Credito,
                T.[Open] = S.[Open],
                T.Ponderado = S.Ponderado,
                T.Visitable = S.Visitable,
                T.Merch = S.Merch,
                T.FechaModificacion = @FechaProceso
        WHEN NOT MATCHED BY TARGET THEN
            INSERT
            (
                Agencia,
                ClienteISMS,
                REEV,
                Tier,
                Custom,
                Gtplus,
                Credito,
                [Open],
                Ponderado,
                Visitable,
                Merch,
                FechaCreacion,
                FechaModificacion
            )
            VALUES
            (
                S.Agencia,
                S.ClienteISMS,
                S.REEV,
                S.Tier,
                S.Custom,
                S.Gtplus,
                S.Credito,
                S.[Open],
                S.Ponderado,
                S.Visitable,
                S.Merch,
                @FechaProceso,
                NULL
            );

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        DECLARE @ErrorMensaje NVARCHAR(4000);
        DECLARE @ErrorSeveridad INT;
        DECLARE @ErrorEstado INT;

        SELECT
            @ErrorMensaje = ERROR_MESSAGE(),
            @ErrorSeveridad = ERROR_SEVERITY(),
            @ErrorEstado = ERROR_STATE();

        RAISERROR(@ErrorMensaje, @ErrorSeveridad, @ErrorEstado);
    END CATCH;
END;
GO
