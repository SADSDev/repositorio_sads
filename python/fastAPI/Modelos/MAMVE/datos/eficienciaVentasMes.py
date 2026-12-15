# Calcula la eficiencia mensual y ponderada de clientes por ruta.

#-----------------------------------
# LIBRERIAS
#-----------------------------------
import pandas as pd


#-----------------------------------
# CLIENTES UNICOS POR MES
#-----------------------------------
def clientes_unicos_por_mes(df_venta: pd.DataFrame) -> pd.DataFrame:
    return (
        df_venta
        .assign(
            Mes=lambda x: x["Fecha"].dt.to_period("M").dt.to_timestamp()
        )
        .groupby(["NUR", "Mes"])
        .agg(
            clientes_unicos=("Cliente", "nunique")
        )
        .reset_index()
    )


#-----------------------------------
# EFICIENCIA POR MES
#-----------------------------------
def eficiencia_por_mes(
    df_clientes_unicos_por_mes: pd.DataFrame,
    df_clientes_activos: pd.DataFrame,
    df_ponderaciones: pd.DataFrame
) -> pd.DataFrame:
    return (
        df_clientes_unicos_por_mes
        .merge(
            df_clientes_activos,
            on="NUR",
            how="left"
        )
        .assign(
            eficiencia=lambda x: x["clientes_unicos"] / x["activos"]
        )
        .sort_values(
            ["NUR", "Mes"],
            ascending=[True, False]
        )
        .assign(
            Mes=lambda x: x.groupby("NUR").cumcount() + 1
        )
        .merge(
            df_ponderaciones,
            on="Mes",
            how="left"
        )
    )


#-----------------------------------
# EFICIENCIA PONDERADA POR RUTA
#-----------------------------------
def eficiencia_ponderada(
    df_eficiencia_mes: pd.DataFrame
) -> pd.DataFrame:
    return (
        df_eficiencia_mes
        .assign(
            valor=lambda x: x["eficiencia"] * x["Peso"]
        )
        .groupby("NUR")
        .agg(
            eficiencia_ponderada=("valor", "sum")
        )
        .reset_index()
    )
