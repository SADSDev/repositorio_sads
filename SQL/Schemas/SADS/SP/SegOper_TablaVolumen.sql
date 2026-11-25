CREATE OR ALTER PROCEDURE PWST.SADS_SegOper_TablaVolumen
(
    @fecha DATE,
    @agencia VARCHAR(200) = NULL,
    @zona VARCHAR(200) = NULL,
    @ruta VARCHAR(200) = NULL,
    @frecuencia INT
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @frecuencia NOT IN (1, 2, 3)
    BEGIN
        THROW 50001, 'La frecuencia debe ser 1, 2 o 3.', 1;
    END;

    DECLARE @fecha_inicio DATE;

    DECLARE @fecha_fin DATE

    SELECT
        @fecha_inicio = F.FechaInicioPeriodo,
        @fecha_fin = F.FechaFinPeriodo
    FROM PWST.SegOper_ObtenerFechasProceso(@fecha, @frecuencia) AS F;

    ;WITH Rutas AS
    (
        SELECT DISTINCT
            R.NUR,
            R.Agencia,
            R.CLO,
            R.Zona
        FROM PWST.SegOper_ObtenerRutas(@agencia, @zona, @ruta) R
        WHERE R.Evaluable = 1
    ),

    Metas AS
    (
        SELECT
            M.NUR,

            SUM(
                CASE
                    WHEN M.Fecha BETWEEN @fecha_inicio AND @fecha_fin
                    THEN M.Valor_Meta
                    ELSE 0
                END
            ) AS MetaVolumen,

            SUM(
                CASE
                    WHEN M.Fecha BETWEEN @fecha_inicio AND @fecha
                    THEN M.Valor_Meta
                    ELSE 0
                END
            ) AS ObjAlDia

        FROM PWST.SADS_SegOper_Metas M

        INNER JOIN Rutas R
            ON R.NUR = M.NUR

        WHERE
            UPPER(M.Indicador) = 'VOLUMEN'
            AND M.Fecha BETWEEN @fecha_inicio AND @fecha_fin

        GROUP BY
            M.NUR
    ),

    Ventas AS
    (
        SELECT
            VD.NUR,
            VD.Cliente,
            VD.Cantidad,
            CASE
                WHEN GTP.Cliente IS NULL THEN 0
                ELSE 1
            END AS EsGTP
        FROM PWST.POWERSTREET_Venta_Diaria VD
        INNER JOIN Metas M
            ON M.NUR = VD.NUR
        LEFT JOIN PWST.CATALOGOS_Clientes_GTP GTP
            ON GTP.Cliente = VD.Cliente
        WHERE
            VD.Fecha BETWEEN @fecha_inicio AND @fecha
    ),

    Avances AS
    (
        SELECT
            NUR,
            SUM(CASE WHEN EsGTP = 0 THEN Cantidad ELSE 0 END) AS AvanceRuta,
            SUM(CASE WHEN EsGTP = 1 THEN Cantidad ELSE 0 END) AS InyeccionGTP
        FROM Ventas
        GROUP BY
            NUR
    ),

    Resultado AS
    (
        SELECT
            R.NUR,
            R.CLO,

            -- Se conserva precisión de tres decimales para coincidir
            -- con la estructura mostrada.
            CAST(
                CEILING(COALESCE(M.MetaVolumen, 0) * 1000) / 1000.0
                AS INT
            ) AS MetaVolumen,

            CAST(COALESCE(A.AvanceRuta, 0) AS DECIMAL(18, 3))
                AS AvanceRuta,

            CAST(COALESCE(A.InyeccionGTP, 0) AS DECIMAL(18, 3))
                AS InyeccionGTP,

            CAST(
                COALESCE(A.AvanceRuta, 0)
                + COALESCE(A.InyeccionGTP, 0)
                AS DECIMAL(18, 3)
            ) AS AvanceTotal,

            CAST(
                CEILING(COALESCE(M.ObjAlDia,0) * 1000) / 1000.0
                AS INT
            ) AS ObjAlDia
        FROM Metas M
        INNER JOIN Rutas R
            ON R.NUR = M.NUR
        LEFT JOIN Avances A
            ON A.NUR = M.NUR
    )

    SELECT
        NUR,
        CLO,
        MetaVolumen,
        AvanceRuta,
        InyeccionGTP,
        AvanceTotal,
        ObjAlDia,
        CAST(
            ROUND(
                AvanceRuta / NULLIF(MetaVolumen,0),
                4
            ) AS DECIMAL(10,4)
        ) AS AlcanceRuta,
        CAST(
            ROUND(
                AvanceTotal / NULLIF(MetaVolumen, 0),
                4
            ) AS DECIMAL(10, 4)
        ) AS AlcanceTotal
    FROM Resultado
    ORDER BY
        NUR;
END;
GO
