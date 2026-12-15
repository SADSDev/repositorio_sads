# Define los datos que recibe el modelo MAMVE.

#-----------------------------------
# LIBRERIAS
#-----------------------------------
from pydantic import BaseModel


#-----------------------------------
# REQUEST DEL MODELO MAMVE
#-----------------------------------
class MAMVERequest(BaseModel):
    anio: int
    mes: int
    meta: float
