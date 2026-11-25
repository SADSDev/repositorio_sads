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

    DECLARE @DiasHabiles INT;
    DECLARE @DiasHabilesTranscurridos INT;
    DECLARE @DiasHabilesRestantes INT;


    -------------------------------------------------------
    SELECT
        @FechaInicioPeriodo = F.FechaInicioPeriodo,
        @FechaFinPeriodo = F.FechaFinPeriodo
    FROM PWST.SegOper_ObtenerFechasProceso(@fecha, @frecuencia) AS F;

    -------------------------------------------------------
    -- Días hábiles del periodo
    -------------------------------------------------------
    SELECT
        @DiasHabiles = COUNT(*)
    FROM PWST.CATALOGOS_Calendario
    WHERE Fecha BETWEEN @FechaInicioPeriodo
                    AND @FechaFinPeriodo
      AND Es_Habil = 1;

    -------------------------------------------------------
    -- Días hábiles transcurridos del periodo
    -------------------------------------------------------
    SELECT
        @DiasHabilesTranscurridos = COUNT(*)
    FROM PWST.CATALOGOS_Calendario
    WHERE Fecha BETWEEN @FechaInicioPeriodo
                    AND @fecha
      AND Es_Habil = 1;

    -------------------------------------------------------
    --Días hábiles restantes
    -------------------------------------------------------
    SET @DiasHabilesRestantes = @DiasHabiles - @DiasHabilesTranscurridos;

    -------------------------------------------------------
    -- Proceso
    -------------------------------------------------------
    ;WITH Rutas AS
    (
        SELECT DISTINCT
            R.NUR,
            R.Agencia,
            R.CLO,
            R.Zona,
            CASE
                WHEN @AgruparPorGrupo = 1 THEN R.Zona
                ELSE R.CLO
            END AS Agrupador
        FROM PWST.SegOper_ObtenerRutas(@agencia, @zona, @ruta) R
        WHERE R.Evaluable = 1
    ),

    ObjetivoVisitas AS
    (
        SELECT
            M.NUR,
            SUM(M.Valor_Meta) AS Meta,
            R.Agrupador
        FROM PWST.SADS_SegOper_Metas M

        INNER JOIN Rutas R
            ON M.NUR = R.NUR

        WHERE
            M.Indicador = 'VISITAS EFECTIVAS'
            AND M.Fecha BETWEEN @FechaInicioPeriodo
                            AND @FechaFinPeriodo

        GROUP BY
            M.NUR,
            R.Agrupador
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
            SUM(ISNULL(Objetivo_Al_Dia, 0)) AS Objetivo_Al_Dia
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
