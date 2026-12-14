CREATE OR ALTER PROCEDURE PWST.SADS_SegOper_VisitasAgencias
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
    SET @agencia = NULLIF(
        REPLACE(LTRIM(RTRIM(@agencia)), ' ', ''),
        ''
    );

    SET @zona = NULLIF(LTRIM(RTRIM(@zona)), '');

    SET @ruta = NULLIF(LTRIM(RTRIM(@ruta)), '');

    DECLARE @AgruparPorGrupo BIT =
        CASE
            WHEN @agencia IS NOT NULL
                 AND CHARINDEX(',', @agencia) = 0
            THEN 1
            ELSE 0
        END;
    -------------------------------------------------------
    -- Declaración de variables
    -------------------------------------------------------


    DECLARE @FechaInicioPeriodo DATE;
    DECLARE @FechaFinPeriodo DATE;

    -------------------------------------------------------
    SELECT
        @FechaInicioPeriodo = F.FechaInicioPeriodo,
        @FechaFinPeriodo = F.FechaFinPeriodo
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
            CASE
                WHEN @AgruparPorGrupo = 1 THEN R.Zona
                ELSE R.CLO
            END AS Agrupador,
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
            R.Zona,
            CASE
                WHEN @AgruparPorGrupo = 1 THEN R.Zona
                ELSE R.CLO
            END
    ),

    ObjetivoVisitas AS
    (
        SELECT
            M.NUR,
            SUM(M.Valor_Meta) AS Meta,
            R.Agrupador,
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
            R.Agrupador,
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
            A.Agrupador,
            A.Meta,
            A.DiasHabiles,
            A.DiasHabilesTranscurridos,
            A.DiasHabilesRestantes,
            B.Avance,
            D.Objetivo_Al_Dia
        FROM ObjetivoVisitas A
        LEFT JOIN AvanceHoy B
            ON A.NUR = B.NUR
        LEFT JOIN ObjetivoAlDia D
            ON A.NUR = D.NUR
    ),

    TablaOperacionCLO AS
    (
        SELECT
            Agrupador,
            SUM(Meta) AS Meta,
            SUM(ISNULL(Avance, 0)) AS Avance,
            SUM(ISNULL(Objetivo_Al_Dia, 0)) AS Objetivo_Al_Dia,
            MAX(DiasHabiles) AS DiasHabiles,
            MAX(DiasHabilesTranscurridos) AS DiasHabilesTranscurridos,
            MAX(DiasHabilesRestantes) AS DiasHabilesRestantes
        FROM TablaOperacionVisitas
        GROUP BY Agrupador
    )

    -------------------------------------------------------
    -- Resultado final
    -------------------------------------------------------
    SELECT
        Agrupador AS CLO,
        CEILING(Meta) AS Meta,
        CEILING(Objetivo_Al_Dia) AS Objetivo_Al_Dia,
        Avance,
        CAST(Avance/Meta AS DECIMAL (10,4)) AS Alcance
    FROM TablaOperacionCLO
    ORDER BY Agrupador;

END;
GO
