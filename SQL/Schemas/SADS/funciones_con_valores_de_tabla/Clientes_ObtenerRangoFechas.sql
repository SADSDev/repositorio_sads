CREATE OR ALTER FUNCTION [PWST].[Clientes_ObtenerRangoFechas]
(
    @Inicio INT,
    @Fin INT,
    @Ainicio INT,
    @Afin INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        CASE
            WHEN @Ainicio < @Afin
                 AND @Inicio < 0
                 AND @Fin > 0
            THEN DATEADD(
                WEEK,
                @Inicio,
                DATEADD(
                    DAY,
                    -(DATEDIFF(
                        DAY,
                        '19000101',
                        DATEFROMPARTS(@Ainicio, 12, 28)
                    ) % 7),
                    DATEFROMPARTS(@Ainicio, 12, 28)
                )
            )
            ELSE DATEADD(
                DAY,
                -5,
                DATEADD(
                    WEEK,
                    -(@Fin - @Inicio),
                    F.FechaFin
                )
            )
        END AS FechaInicio,
        F.FechaFin
    FROM
    (
        VALUES
        (
            DATEADD(
                DAY,
                (@Fin - 1) * 7 + 6,
                DATEADD(
                    DAY,
                    -(DATEDIFF(
                        DAY,
                        '19000101',
                        DATEFROMPARTS(@Afin, 1, 4)
                    ) % 7) - 1,
                    DATEFROMPARTS(@Afin, 1, 4)
                )
            )
        )
    ) AS F(FechaFin)
);
