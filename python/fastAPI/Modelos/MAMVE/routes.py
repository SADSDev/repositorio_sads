# Define el endpoint de ejecución del modelo MAMVE.

#-----------------------------------
# LIBRERIAS
#-----------------------------------
import json

from fastapi import APIRouter
from fastapi.responses import JSONResponse


#-----------------------------------
# IMPORTS
#-----------------------------------
from MAMVE.modeloMAMVE import modeloMAMVE
from MAMVE.Schemas.request import MAMVERequest


#-----------------------------------
# ROUTER MAMVE
#-----------------------------------
router = APIRouter(
    prefix="/mamve",
    tags=["MAMVE"]
)


#-----------------------------------
# EJECUCION DEL MODELO MAMVE
#-----------------------------------
@router.post("")
def ejecutar_mamve(request: MAMVERequest):
    resultado = modeloMAMVE(request)
    return JSONResponse(
        content=json.loads(resultado.to_json(orient="records"))
    )
