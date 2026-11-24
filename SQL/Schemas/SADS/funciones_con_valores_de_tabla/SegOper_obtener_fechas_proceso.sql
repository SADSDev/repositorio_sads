--------------------------------------------------------------------
-- Esta funcion se usa en los sp de SegOper_
-- Obtiene la fecha de inicio del día, semana o mes segun una fecha y frecuencia dada
--y una fecha de inicio del periodo
---------------------------------------------------------------------

CREATE FUNCTION PWST.SegOper_ObtenerFechasProceso
(
    @fecha DATE,
    @frecuencia INT
)
RETURNS @Resultado TABLE
(
    FechaInicioPeriodo DATE,
    FechaFinPeriodo DATE,
    FechaCorte DATE
)
AS
BEGIN

    DECLARE @Hoy DATE;
    DECLARE @FechaInicioPeriodo DATE;
    DECLARE @FechaFinPeriodo DATE;
    DECLARE @FechaCorte DATE;
    
    DECLARE @Mes DATE = DATEFROMPARTS(YEAR(@fecha), MONTH(@fecha), 1);
    -------------------------------------------------------
    -- Fecha de corte
    -------------------------------------------------------
    IF YEAR(@fecha) = YEAR(GETDATE())
       AND MONTH(@fecha) = MONTH(GETDATE())
    BEGIN
        SET @Hoy = CAST(GETDATE() AS DATE);
    END
    ELSE
    BEGIN
        SET @Hoy = EOMONTH(@fecha);
    END

    -------------------------------------------------------
    -- Frecuencia diaria
    -------------------------------------------------------
    IF @frecuencia = 1
    BEGIN
        SET @FechaInicioPeriodo = @fecha;
        SET @FechaFinPeriodo = @fecha;
        SET @FechaCorte = @fecha;
    END

    -------------------------------------------------------
    -- Frecuencia semanal
    -------------------------------------------------------
    ELSE IF @frecuencia = 2
    BEGIN
        -- Lunes
        SET @FechaInicioPeriodo =
            DATEADD(
                DAY,
                -(DATEDIFF(DAY, '19000101', @fecha) % 7),
                @fecha
            );

        -- Domingo
        SET @FechaFinPeriodo =
            DATEADD(DAY, 6, @FechaInicioPeriodo);

        -- Limitar inicio al primer día del mes cuando el 1 delmes no empieza en lunes
        IF @FechaInicioPeriodo < DATEFROMPARTS(YEAR(@fecha), MONTH(@fecha), 1)
            SET @FechaInicioPeriodo = DATEFROMPARTS(YEAR(@fecha), MONTH(@fecha), 1);

        -- Limitar fin al último día del mes cuando el 31 del mes es antes del domingo
        IF @FechaFinPeriodo > EOMONTH(@fecha)
            SET @FechaFinPeriodo = EOMONTH(@fecha);

        -- Fecha de corte
        IF @Hoy < @FechaFinPeriodo
            SET @FechaCorte = @fecha;
        ELSE
            SET @FechaCorte = @FechaFinPeriodo;
    END

    -------------------------------------------------------
    -- Frecuencia mensual
    -------------------------------------------------------
    ELSE IF @frecuencia = 3
    BEGIN
        SET @FechaInicioPeriodo =
            DATEFROMPARTS(YEAR(@fecha), MONTH(@fecha), 1);

        SET @FechaFinPeriodo = EOMONTH(@fecha);
        
        IF @Hoy < @FechaFinPeriodo
            SET @FechaCorte = @fecha;
        ELSE
            SET @FechaCorte = @FechaFinPeriodo;
    END

    -------------------------------------------------------
    -- Resultado
    -------------------------------------------------------
    IF @FechaInicioPeriodo IS NOT NULL
       AND @FechaFinPeriodo IS NOT NULL
       AND @FechaCorte IS NOT NULL
    BEGIN
        INSERT INTO @Resultado
        (
            FechaInicioPeriodo,
            FechaFinPeriodo,
            FechaCorte
        )
        VALUES
        (
            @FechaInicioPeriodo,
            @FechaFinPeriodo,
            @FechaCorte
        );
    END

    RETURN;
END;
