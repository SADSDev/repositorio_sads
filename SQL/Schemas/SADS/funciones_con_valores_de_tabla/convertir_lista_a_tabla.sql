---------------------------------------------------
-- Esta función es de libre uso, convierte un string 
--con forma de lista tipo 'ob1, obj2, obj3,...,objn'
--y lo convierte en una tabla
------------------------------------------


CREATE  OR ALTER FUNCTION PWST.Convertir_lista_a_tabla
(
    @Lista VARCHAR(200),
    @Separador VARCHAR(100)
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        LTRIM(RTRIM(N.Nodo.value('.', 'VARCHAR(200)'))) AS Valor
    FROM
    (   
        SELECT CAST(
            '<r><v>'
            + REPLACE(
                REPLACE(
                    REPLACE(
                        REPLACE(ISNULL(@Lista, ''), '&', '&amp;'),
                        '<', '&lt;'
                    ),
                    '>', '&gt;'
                ),
                @Separador,
                '</v><v>'
            )
            + '</v></r>' AS XML
        ) AS XmlData
    ) AS X
    CROSS APPLY X.XmlData.nodes('/r/v') AS N(Nodo)
    WHERE LTRIM(RTRIM(N.Nodo.value('.', 'VARCHAR(200)'))) <> ''
);
