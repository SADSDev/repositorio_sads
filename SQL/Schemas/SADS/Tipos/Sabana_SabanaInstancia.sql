/* Tipo de tabla para la carga de PWST.CATALOGOS_Sabana.
    Que contiene las columnas que debe exigir el excel, columnas
    adicionales se agregan en el sp de CargarSabana
 */

IF TYPE_ID(N'PWST.SabanaInstancia') IS NULL
BEGIN
    EXEC(N'
        CREATE TYPE [PWST].[SabanaInstancia] AS TABLE
        (
            ClienteISMS VARCHAR(50) NOT NULL,
            REEV VARCHAR(50) NULL,
            Tier VARCHAR(50) NULL,
            Custom VARCHAR(50) NULL,
            Gtplus INT NULL,
            Credito FLOAT NULL,
            [Open] INT NULL,
            Ponderado INT NULL,
            Visitable INT NULL,
            Merch INT NULL
        )
    ');
END;
GO
