CREATE OR ALTER PROCEDURE PWST.SADS_SegOper_TablaVisitas
(
    @fecha DATE,
    @agencia VARCHAR(200) = NULL,
    @zona VARCHAR(200)=NULL,
    @ruta VARCHAR(200)=NULL,
    @frecuencia INT
)   
AS
BEGIN
    SET NOCOUNT ON;
    -------------------------------------------------------
    -- Declaración de variables
    -------------------------------------------------------
    DECLARE @FechaInicioPeriodo DATE;
    DECLARE @FechaFinPeriodo DATE;
    DECLARE @FechaCorte DATE;

    -------------------------------------------------------
    SELECT
        @FechaInicioPeriodo = F.FechaInicioPeriodo,
        @FechaFinPeriodo = F.FechaFinPeriodo,
        @FechaCorte = F.FechaCorte
    FROM PWST.SegOper_ObtenerFechasProceso(@fecha, @frecuencia) AS F;

    -------------------------------------------------------
    -- Proceso
    -------------------------------------------------------
    ;WITH Rutas AS
    (
        SELECT
            R.NUR,
            R.Agencia,
            R.CLO,
            R.Zona,
            COUNT(CASE
                WHEN C.Es_Habil = 1
                 AND (R.Agencia <> 8 OR C.Dia_Semana BETWEEN 1 AND 5)
                THEN 1
            END) AS DiasHabiles,
            COUNT(CASE
                WHEN C.Es_Habil = 1
                 AND (R.Agencia <> 8 OR C.Dia_Semana BETWEEN 1 AND 5)
                 AND C.Fecha <= @fecha
                THEN 1
            END) AS DiasHabilesTranscurridos,
            COUNT(CASE
                WHEN C.Es_Habil = 1
                 AND (R.Agencia <> 8 OR C.Dia_Semana BETWEEN 1 AND 5)
                 AND C.Fecha > @fecha
                THEN 1
            END) AS DiasHabilesRestantes
        FROM PWST.SegOper_ObtenerRutas(@agencia, @zona, @ruta) R
        LEFT JOIN PWST.CATALOGOS_Calendario C
            ON C.Fecha BETWEEN @FechaInicioPeriodo AND @FechaFinPeriodo
        WHERE R.Evaluable = 1
        GROUP BY
            R.NUR,
            R.Agencia,
            R.CLO,
            R.Zona
    ),

    ObjetivoVisitas AS
    (
        SELECT
            M.NUR,
            SUM(M.Valor_Meta) AS Meta,
            R.CLO,
            R.DiasHabiles,
            R.DiasHabilesTranscurridos,
            R.DiasHabilesRestantes
        FROM PWST.SADS_SegOper_Metas M

        INNER JOIN Rutas R
            ON M.NUR = R.NUR

        WHERE
            M.Indicador = 'VISITAS EFECTIVAS'
            AND M.Fecha BETWEEN @FechaInicioPeriodo
                            AND @FechaFinPeriodo

        GROUP BY
            M.NUR,
            R.CLO,
            R.DiasHabiles,
            R.DiasHabilesTranscurridos,
            R.DiasHabilesRestantes
    ),

    -------------------------------------------------------
    AvanceHoy AS
    (
        SELECT
            A.NUR,
            SUM(A.Visitas_Con_Compras) AS Avance,
            MAX(A.Visitas_Programadas) AS Visitas_Programadas
        FROM PWST.POWERSTREET_Seguimiento_Indicadores A
        LEFT JOIN Rutas B
            ON A.NUR = B.NUR
        WHERE
            A.Fecha BETWEEN @FechaInicioPeriodo AND @fecha
            AND (
                @agencia IS NULL
                OR CHARINDEX(
                    ',' + CONVERT(VARCHAR(10), B.Agencia) + ',',
                    ',' + @agencia + ','
                ) > 0
            )
        GROUP BY
            A.NUR
    ),

    ObjetivoAlDia AS
    (
        SELECT
            M.NUR,
            SUM(M.Valor_Meta) AS Objetivo_Al_Dia
        FROM PWST.SADS_SegOper_Metas M
        INNER JOIN Rutas R
            ON M.NUR = R.NUR
        WHERE
            M.Indicador = 'VISITAS EFECTIVAS'
            AND M.Fecha BETWEEN @FechaInicioPeriodo AND @fecha
        GROUP BY
            M.NUR
    ),

    -------------------------------------------------------
    TablaOperacionVisitas AS
    (
        SELECT
            A.NUR,
            A.CLO,
            A.Meta,
            A.DiasHabiles,
            A.DiasHabilesTranscurridos,
            A.DiasHabilesRestantes,
            B.Avance,
            D.Objetivo_Al_Dia,
            CAST(ROUND(B.Avance / NULLIF(A.Meta,0),4) AS DECIMAL(10,4)) AS Cobertura_Meta,
            CAST(B.Avance - CEILING(D.Objetivo_Al_Dia) AS INT) AS Avance_VS_Obj_Al_Dia,
            CASE
                WHEN (B.Avance - D.Objetivo_Al_Dia) < 0
                THEN CASE
                    WHEN A.DiasHabilesRestantes > 0
                    THEN ISNULL(
                        CAST(
                            ROUND(
                                ABS(B.Avance - D.Objetivo_Al_Dia) / NULLIF(A.DiasHabilesRestantes,0),
                                2
                            ) AS DECIMAL(10,2)
                        ),
                        0
                    )
                    ELSE CAST(
                        ROUND(
                            ABS(B.Avance - D.Objetivo_Al_Dia),
                            2
                        ) AS DECIMAL(10,2)
                    )
                END
                ELSE 0
            END AS Visitas_Adicionales_Por_Dia
        FROM ObjetivoVisitas A
        LEFT JOIN AvanceHoy B
            ON A.NUR = B.NUR
        LEFT JOIN ObjetivoAlDia D
            ON A.NUR = D.NUR
    )
    -------------------------------------------------------
    -- Resultado final
    -------------------------------------------------------
    SELECT
        NUR,
        CLO,
        CEILING(Meta) AS Meta,
        Avance,
        Cobertura_Meta,
        CEILING(Objetivo_Al_Dia) AS Objetivo_Al_Dia ,
        Avance_VS_Obj_Al_Dia ,
        CEILING(Visitas_Adicionales_Por_Dia) AS Visitas_Adicionales_Por_Dia
    FROM TablaOperacionVisitas
    ORDER BY CLO;

END;
GO
