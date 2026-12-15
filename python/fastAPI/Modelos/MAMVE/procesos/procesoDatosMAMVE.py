# Obtiene y procesa los datos históricos requeridos por MAMVE.

#-----------------------------------
# LIBRERIAS
#-----------------------------------
import logging
from datetime import datetime, timedelta

import pandas as pd
from dateutil.relativedelta import relativedelta

logger = logging.getLogger("uvicorn.error")


#-----------------------------------
# IMPORTS
#-----------------------------------
from Core.validarDataFrame import validar_dataframe
from MAMVE.Config.parametros import obtener_ponderaciones
from MAMVE.datos.SQL import obtener_tabla_ventas, obtener_tabla_ux
from MAMVE.datos.clientesActivos import clientes_activos
from MAMVE.datos.eficienciaVentasMes import (
    clientes_unicos_por_mes,
    eficiencia_por_mes,
    eficiencia_ponderada
)
from MAMVE.datos.frecuenciaRecompraEsperada import (
    venta_por_cliente,
    tickets_por_ruta_mes,
    frecuencia_por_mes,
    frecuencia_ponderada
)
from MAMVE.procesos.compradoresEsperados import compradores_esperados


#-----------------------------------
# PROCESO DE DATOS DEL MODELO MAMVE
#-----------------------------------
def obtener_datos_modelo_mamve(anio: int, mes: int) -> dict:
    #-----------------------------------
    # OBTENCION DE PONDERACIONES Y FECHAS
    #-----------------------------------
    df_ponderaciones = obtener_ponderaciones()
    validar_dataframe(df_ponderaciones, "df_ponderaciones")

    fecha_objetivo = datetime(anio, mes, 1)
    total_meses = int(df_ponderaciones["Mes"].max())
    fecha_inicio = fecha_objetivo - relativedelta(months=total_meses)
    fecha_fin = fecha_objetivo - timedelta(days=1)

    #-----------------------------------
    # OBTENCION DE VENTAS Y UNIVERSO DE CLIENTES
    #-----------------------------------
    logger.info("MAMVE | obteniendo ventas históricas de todas las rutas")
    df_venta = obtener_tabla_ventas(
        fecha_inicio=fecha_inicio,
        fecha_fin=fecha_fin
    )
    validar_dataframe(df_venta, "df_venta")
    df_venta["Fecha"] = pd.to_datetime(df_venta["Fecha"])

    logger.info("MAMVE | obteniendo universo de clientes de todas las rutas")
    df_ux = obtener_tabla_ux()
    validar_dataframe(df_ux, "df_ux")

    #-----------------------------------
    # CALCULO DE CLIENTES ESPERADOS
    #-----------------------------------
    df_clientes_activos = clientes_activos(df_ux)
    df_clientes_unicos_por_mes = clientes_unicos_por_mes(df_venta)
    df_eficiencia_por_mes = eficiencia_por_mes(
        df_clientes_unicos_por_mes,
        df_clientes_activos,
        df_ponderaciones
    )
    df_eficiencia_ponderada = eficiencia_ponderada(df_eficiencia_por_mes)
    df_compradores_esperados = compradores_esperados(
        df_clientes_activos,
        df_eficiencia_ponderada
    )

    #-----------------------------------
    # CALCULO DE FRECUENCIA DE RECOMPRA ESPERADA
    #-----------------------------------
    df_venta_por_cliente = venta_por_cliente(df_venta)
    df_tickets_por_ruta_mes = tickets_por_ruta_mes(df_venta_por_cliente)
    df_frecuencia_por_mes = frecuencia_por_mes(
        df_tickets_por_ruta_mes,
        df_clientes_unicos_por_mes,
        df_ponderaciones
    )
    df_frecuencia_recompra_esperada = frecuencia_ponderada(
        df_frecuencia_por_mes
    )

    #-----------------------------------
    # CALCULO DE VISITAS EFECTIVAS ESPERADAS
    #-----------------------------------
    df_visitas_efectivas_esperadas = (
        df_compradores_esperados
        .merge(
            df_frecuencia_recompra_esperada,
            on="NUR",
            how="inner"
        )
        .assign(
            Visitas_Efectivas_Esperadas=lambda x:
                x["clientes_esperados"] * x["frecuencia_ponderada"]
        )
        [["NUR", "Visitas_Efectivas_Esperadas"]]
    )
    validar_dataframe(
        df_visitas_efectivas_esperadas,
        "df_visitas_efectivas_esperadas"
    )

    #-----------------------------------
    # RESULTADOS
    #-----------------------------------
    return {
        "df_compradores_esperados": df_compradores_esperados,
        "df_frecuencia_recompra_esperada": df_frecuencia_recompra_esperada,
        "df_visitas_efectivas_esperadas": df_visitas_efectivas_esperadas
    }
