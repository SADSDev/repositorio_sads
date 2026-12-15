# Obtiene de SQL las ventas históricas y el universo de clientes de todas las rutas.

#-----------------------------------
# LIBRERIAS
#-----------------------------------
from datetime import date

import pandas as pd
from sqlalchemy import text


#-----------------------------------
# IMPORTS
#-----------------------------------
from Config.conexion_SQL import (
    manejar_error_conexion_sql,
    obtener_motor
)


#-----------------------------------
# VENTAS HISTORICAS DE TODAS LAS RUTAS EVALUABLES
#-----------------------------------
@manejar_error_conexion_sql
def obtener_tabla_ventas(
    fecha_inicio: date,
    fecha_fin: date
) -> pd.DataFrame:
    motor = obtener_motor()
    return pd.read_sql(
        text("""
            WITH rutas AS (
                SELECT NUR
                FROM PWST.CATALOGOS_Vendedores
                WHERE Evaluable = 1
            ),
            clientes_rutas AS (
                SELECT
                    R.NUR,
                    UX.Codigo_GLN
                FROM rutas AS R
                INNER JOIN PWST.POWERSTREET_Universo_Clientes AS UX
                    ON R.NUR = UX.NUR
            ),
            ventas_sin_gtp AS (
                SELECT
                    A.Fecha,
                    R.NUR,
                    R.Codigo_GLN,
                    A.Cantidad,
                    CASE
                        WHEN B.Cliente IS NOT NULL THEN 1
                        ELSE 0
                    END AS existe_en_B
                FROM PWST.POWERSTREET_Venta_Diaria AS A
                LEFT JOIN PWST.CATALOGOS_Clientes_GTP AS B
                    ON A.Cliente = B.Cliente
                INNER JOIN clientes_rutas AS R
                    ON A.Cliente = R.Codigo_GLN
                WHERE A.Fecha BETWEEN :fecha_inicio AND :fecha_fin
                    AND A.NUR <> '1125632M29'
            )
            SELECT
                Fecha,
                DATEFROMPARTS(YEAR(Fecha), MONTH(Fecha), 1) AS Mes,
                NUR,
                Codigo_GLN AS Cliente,
                Cantidad
            FROM ventas_sin_gtp
            WHERE existe_en_B = 0
            ORDER BY Fecha DESC, NUR ASC
        """),
        motor,
        params={
            "fecha_inicio": fecha_inicio,
            "fecha_fin": fecha_fin
        }
    )


#-----------------------------------
# UNIVERSO DE CLIENTES DE TODAS LAS RUTAS EVALUABLES
#-----------------------------------
@manejar_error_conexion_sql
def obtener_tabla_ux() -> pd.DataFrame:
    motor = obtener_motor()
    return pd.read_sql(
        text("""
            WITH rutas AS (
                SELECT NUR
                FROM PWST.CATALOGOS_Vendedores
                WHERE Evaluable = 1
                    AND NUR <> '1125632M29'
            )
            SELECT
                UX.Agencia,
                UX.NUR,
                UX.Codigo_GLN,
                UX.Status
            FROM PWST.POWERSTREET_Universo_Clientes AS UX
            INNER JOIN rutas AS R
                ON UX.NUR = R.NUR
        """),
        motor
    )
