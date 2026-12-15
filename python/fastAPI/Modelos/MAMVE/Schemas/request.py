# Define los datos que recibe el modelo MAMVE.

#-----------------------------------
# LIBRERIAS
#-----------------------------------
from pydantic import BaseModel, StrictFloat, StrictInt


#-----------------------------------
# REQUEST DEL MODELO MAMVE
#-----------------------------------
class MAMVERequest(BaseModel):
    anio: StrictInt
    mes: StrictInt
    meta: StrictInt | StrictFloat
