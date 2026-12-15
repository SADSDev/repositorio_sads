#datos que el usuarioo enviaria

#-----------------------------------
#LIBRERIAS
#-----------------------------------
from pydantic import BaseModel, StrictInt, StrictStr, StrictFloat

#----------------------------------------------------
# IMPORTS
#----------------------------------------------------


#----------------------------------------------------------
# DATOS ESPERADOS A INGRESAR POR EL USUARIO
#--------------------------------------------------------
class MetaMarca(BaseModel):
    marca: StrictStr
    meta: StrictInt | StrictFloat

class MAMRequest(BaseModel):
    mes: StrictInt
    anio: StrictInt
    agencia: StrictInt
    meta_neta: StrictInt | StrictFloat
    meta_gtp: StrictInt | StrictFloat
    meta_mm: StrictInt | StrictFloat

    marcas_estrategicas: list[MetaMarca]
