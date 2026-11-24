---------------------------------------------------
-- Esta función se usa en los SP´s con prefigo SegOper_
--devuelve una tabla con las agencias, supervisores y
-- rutas a evaluar 
----------------------------------------------------

CREATE OR ALTER FUNCTION PWST.SegOper_ObtenerRutas
(
    @agencia VARCHAR(200),
    @zona VARCHAR(200),
    @ruta VARCHAR(200)
)
RETURNS TABLE
AS
RETURN
(
    SELECT DISTINCT
        V.NUR,
        A.Agencia,
        A.CLO,
        V.Grupo AS Zona,
        V.Evaluable,
        CONCAT(
            'R',
            SUBSTRING(
                V.NUR,
                PATINDEX('%[A-Z]%', V.NUR) + 1,
                LEN(V.NUR)
            )
        ) AS Ruta
    FROM PWST.CATALOGOS_Vendedores V
    INNER JOIN PWST.CATALOGOS_Agencias A
        ON V.NUR LIKE A.Clave_NUR + '%'
    WHERE
        (
            @agencia IS NULL
            OR EXISTS
            (
                SELECT 1
                FROM PWST.Convertir_lista_a_tabla(@agencia, ',') FA
                WHERE FA.Valor = CONVERT(VARCHAR(10), A.Agencia)
            )
        )
        AND
        (
            @zona IS NULL
            OR EXISTS
            (
                SELECT 1
                FROM PWST.Convertir_lista_a_tabla(@zona, ',') FZ
                WHERE FZ.Valor = V.Grupo
            )
        )
        AND
        (
            @ruta IS NULL
            OR EXISTS
            (
                SELECT 1
                FROM PWST.Convertir_lista_a_tabla(@ruta, ',') FR
                WHERE FR.Valor = CONCAT(
                    'R',
                    SUBSTRING(
                        V.NUR,
                        PATINDEX('%[A-Z]%', V.NUR) + 1,
                        LEN(V.NUR)
                    )
                )
            )
        )
);