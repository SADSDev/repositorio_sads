# Calcula el peso de visitas efectivas esperadas por ruta para MAMVE.

#-----------------------------------
# IMPORTS
#-----------------------------------
from Core.redondear import redondear_conservando_total
from MAMVE.Schemas.request import MAMVERequest
from MAMVE.procesos.procesoDatosMAMVE import obtener_datos_modelo_mamve


#-----------------------------------
# MODELO MAMVE
#-----------------------------------
def modeloMAMVE(request: MAMVERequest):
    resultados = obtener_datos_modelo_mamve(
        anio=request.anio,
        mes=request.mes
    )

    df_visitas_efectivas_esperadas = resultados[
        "df_visitas_efectivas_esperadas"
    ]

    #-----------------------------------
    # PESO Y META DE VISITAS POR RUTA
    #-----------------------------------
    df_mamve = (
        df_visitas_efectivas_esperadas
        .assign(
            peso_visitas=lambda x:
                x["Visitas_Efectivas_Esperadas"]
                / x["Visitas_Efectivas_Esperadas"].sum(),
            meta_visitas=lambda x:
                x["peso_visitas"] * request.meta
        )
        [["NUR", "meta_visitas"]]
        .assign(
            meta_visitas=lambda x: redondear_conservando_total(
                x,
                "meta_visitas",
                request.meta
            )
        )
    )

    return df_mamve
