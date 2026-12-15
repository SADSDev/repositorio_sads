# Obtiene las ponderaciones mensuales utilizadas por el modelo MAMVE.

#-----------------------------------
# LIBRERIAS
#-----------------------------------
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
# OBTENCION DE PONDERACIONES
#-----------------------------------
@manejar_error_conexion_sql
def obtener_ponderaciones() -> pd.DataFrame:
    motor = obtener_motor()
    return pd.read_sql(
        text("""
            SELECT *
            FROM PWST.ANALYTICS_MAM_Ponderaciones
        """),
        motor
    )
