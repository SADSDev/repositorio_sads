-- Este SP actualiza la meta mensual de la cantidad de visitas efectivas que
-- cada ruta debe hacer mensualmente, en base a la meta fija mensual de clientes
--y a los días operativos del mes de la meta
--Esta programado en un job para correr cada día ultimo del mes en curso

CREATE OR ALTER PROCEDURE PWST.SADS_ActualizarMetasVisitas
(
    @Mes_a_actualizar DATE
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Mes_Meta DATE;

    SET @Mes_Meta = DATEFROMPARTS(
        YEAR(@Mes_a_actualizar),
        MONTH(@Mes_a_actualizar),
        1
    );

    ----------------------------------------------------
    -- Rutas y días operativos
    ----------------------------------------------------

    SELECT
        N.NUR,
        SUM(
            CASE
                WHEN C.Es_Habil = 1
                    AND (
                        N.NUR NOT LIKE '%1125632%'
                        OR C.Dia_Semana NOT IN (6, 7)
                    )
                THEN 1
                ELSE 0
            END
        ) AS Dias_Operativos
    INTO #Rutas
    FROM
    (
        SELECT DISTINCT MM.NUR
        FROM PWST.SADS_SegOper_Metas_Mensuales AS MM
        WHERE MM.Mes = @Mes_Meta
          AND MM.CategoriaId = 2
          AND MM.Indicador = 'VISITAS EFECTIVAS'
    ) AS N
    CROSS JOIN PWST.CATALOGOS_Calendario AS C
    WHERE C.Fecha >= @Mes_Meta
      AND C.Fecha < DATEADD(MONTH, 1, @Mes_Meta)
    GROUP BY N.NUR;

    ----------------------------------------------------
    -- Limpiar metas existentes
    ----------------------------------------------------

    DELETE M
    FROM PWST.SADS_SegOper_Metas AS M
    WHERE M.Fecha >= @Mes_Meta
      AND M.Fecha < DATEADD(MONTH, 1, @Mes_Meta)
      AND M.CategoriaId = 2
      AND M.Indicador = 'VISITAS EFECTIVAS';

    ----------------------------------------------------
    -- Insertar metas diarias
    ----------------------------------------------------

    INSERT INTO PWST.SADS_SegOper_Metas
    (
        Fecha,
        NUR,
        CategoriaId,
        Indicador,
        Valor_Meta
    )
    SELECT
        C.Fecha,
        O.NUR,
        O.CategoriaId,
        O.Indicador,
        ROUND(
            1.0 * O.Valor_Meta / NULLIF(R.Dias_Operativos, 0),
            3
        )
    FROM PWST.SADS_SegOper_Metas_Mensuales AS O
    INNER JOIN #Rutas AS R
        ON O.NUR = R.NUR
    INNER JOIN PWST.CATALOGOS_Calendario AS C
        ON C.Fecha >= @Mes_Meta
        AND C.Fecha < DATEADD(MONTH, 1, @Mes_Meta)
    WHERE O.Mes = @Mes_Meta
      AND O.CategoriaId = 2
      AND O.Indicador = 'VISITAS EFECTIVAS'
      AND C.Es_Habil = 1
      AND (
          O.NUR NOT LIKE '%1125632%'
          OR C.Dia_Semana NOT IN (6, 7)
      );

    DROP TABLE #Rutas;
END;
GO
