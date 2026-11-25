CREATE OR ALTER PROCEDURE PWST.SADS_SegOper_TablaVisitas_Grafico
(
    @fecha DATE,
    @agencia VARCHAR(200)=NULL,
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

    DECLARE @DiasHabiles INT;
    DECLARE @DiasHabilesTranscurridos INT;

    -------------------------------------------------------
    SELECT
        @FechaInicioPeriodo = F.FechaInicioPeriodo,
        @FechaFinPeriodo = F.FechaFinPeriodo,
        @FechaCorte = F.FechaCorte
    FROM PWST.SegOper_ObtenerFechasProceso(@fecha, @frecuencia) AS F;


    -------------------------------------------------------
    -- Días hábiles
    -------------------------------------------------------

    SELECT
        @DiasHabiles = COUNT(*)
    FROM PWST.CATALOGOS_Calendario
    WHERE Fecha BETWEEN @FechaInicioPeriodo
                    AND @FechaFinPeriodo
      AND Es_Habil = 1;

    -------------------------------------------------------
    -- Días hábiles transcurridos
    -------------------------------------------------------

    SELECT
        @DiasHabilesTranscurridos = COUNT(*)
    FROM PWST.CATALOGOS_Calendario
    WHERE Fecha BETWEEN @FechaInicioPeriodo
                    AND @FechaCorte
      AND Es_Habil = 1;

    -------------------------------------------------------
    -- Proceso
    -------------------------------------------------------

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

    Meta AS
    (
        SELECT
            M.NUR,
            SUM(M.Valor_Meta) AS Meta
        FROM PWST.SADS_SegOper_Metas M

        INNER JOIN Rutas R
            ON M.NUR = R.NUR

        WHERE
            M.Indicador = 'VISITAS EFECTIVAS'
            AND M.Fecha BETWEEN @FechaInicioPeriodo
                            AND @FechaFinPeriodo

        GROUP BY
            M.NUR
    ),

    AvanceHoy AS
    (
        SELECT

            A.NUR,

            COALESCE(SUM(A.Visitas_Con_Compras),0) AS Avance

        FROM PWST.POWERSTREET_Seguimiento_Indicadores A

        INNER JOIN Rutas R
            ON A.NUR = R.NUR

        WHERE
            A.Fecha BETWEEN @FechaInicioPeriodo AND @fecha
        GROUP BY

            A.NUR
    ),

    Meta_Al_Dia AS
    (
        SELECT
            M.NUR,
            SUM(M.Valor_Meta) AS Debe_Haber
        FROM PWST.SADS_SegOper_Metas M

        INNER JOIN Rutas R
            ON M.NUR = R.NUR

        WHERE
            M.Indicador = 'VISITAS EFECTIVAS'
            AND M.Fecha BETWEEN @FechaInicioPeriodo AND @fecha

        GROUP BY
            M.NUR
    ),

    Operacion AS
    (
        SELECT
            CEILING(SUM(M.Meta)) AS Meta,
            CEILING(SUM(D.Debe_Haber)) AS Debe_Haber,
            CEILING(SUM(A.Avance)) AS Avance

        FROM Meta M

        LEFT JOIN Meta_Al_Dia D
            ON M.NUR = D.NUR

        LEFT JOIN AvanceHoy A
            ON M.NUR = A.NUR
    )

    SELECT
        Meta,
        Debe_Haber,
        Avance
    FROM Operacion;

END
