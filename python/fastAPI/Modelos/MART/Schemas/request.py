#datos que el usuarioo enviaria

#-----------------------------------
#LIBRERIAS
#-----------------------------------
from pydantic import BaseModel, StrictInt

#----------------------------------------------------
# IMPORTS
#----------------------------------------------------


#----------------------------------------------------------
# DATOS ESPERADOS A INGRESAR POR EL USUARIO
#--------------------------------------------------------
class MARTRequest(BaseModel):
    mes: StrictInt
    anio: StrictInt
    agencia: StrictInt
