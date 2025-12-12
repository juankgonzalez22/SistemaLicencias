-- =====================================================
-- Script de creación de base de datos
-- Sistema de Licencias de Conducir - Ecuador
-- =====================================================

-- Crear base de datos si no existe
CREATE DATABASE IF NOT EXISTS sistema_licencias
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE sistema_licencias;

-- =====================================================
-- Tabla: conductores
-- Almacena la información de los conductores
-- =====================================================
CREATE TABLE IF NOT EXISTS conductores (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    cedula VARCHAR(10) NOT NULL UNIQUE,
    nombres VARCHAR(100) NOT NULL,
    apellidos VARCHAR(100) NOT NULL,
    fecha_nacimiento DATE NOT NULL,
    direccion VARCHAR(255),
    telefono VARCHAR(10),
    email VARCHAR(100),
    tipo_sangre VARCHAR(5),
    documentos_validados BOOLEAN DEFAULT FALSE,
    observaciones TEXT,
    fecha_registro TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_cedula (cedula),
    INDEX idx_nombres (nombres, apellidos)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================
-- Tabla: pruebas_psicometricas
-- Almacena las pruebas psicométricas realizadas
-- =====================================================
CREATE TABLE IF NOT EXISTS pruebas_psicometricas (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    conductor_id BIGINT NOT NULL,
    nota_reaccion DECIMAL(5,2) NOT NULL,
    nota_atencion DECIMAL(5,2) NOT NULL,
    nota_coordinacion DECIMAL(5,2) NOT NULL,
    nota_percepcion DECIMAL(5,2) NOT NULL,
    nota_psicologica DECIMAL(5,2) NOT NULL,
    promedio DECIMAL(5,2) GENERATED ALWAYS AS (
        (nota_reaccion + nota_atencion + nota_coordinacion + nota_percepcion + nota_psicologica) / 5
    ) STORED,
    aprobado BOOLEAN GENERATED ALWAYS AS (
        ((nota_reaccion + nota_atencion + nota_coordinacion + nota_percepcion + nota_psicologica) / 5) >= 70
    ) STORED,
    observaciones TEXT,
    fecha_realizacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (conductor_id) REFERENCES conductores(id) ON DELETE CASCADE,
    INDEX idx_conductor (conductor_id),
    INDEX idx_fecha (fecha_realizacion)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================
-- Tabla: licencias
-- Almacena las licencias emitidas
-- =====================================================
CREATE TABLE IF NOT EXISTS licencias (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    numero_licencia VARCHAR(50) NOT NULL UNIQUE,
    conductor_id BIGINT NOT NULL,
    tipo_licencia ENUM('TIPO_A', 'TIPO_B', 'TIPO_C', 'TIPO_D', 'TIPO_E', 'TIPO_F') NOT NULL,
    fecha_emision DATE NOT NULL,
    fecha_vencimiento DATE NOT NULL,
    activa BOOLEAN DEFAULT TRUE,
    prueba_psicometrica_id BIGINT,
    observaciones TEXT,
    fecha_registro TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (conductor_id) REFERENCES conductores(id) ON DELETE CASCADE,
    FOREIGN KEY (prueba_psicometrica_id) REFERENCES pruebas_psicometricas(id),
    INDEX idx_numero_licencia (numero_licencia),
    INDEX idx_conductor (conductor_id),
    INDEX idx_tipo (tipo_licencia),
    INDEX idx_estado (activa, fecha_vencimiento)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================
-- Tabla: auditoria
-- Registra las operaciones realizadas en el sistema
-- =====================================================
CREATE TABLE IF NOT EXISTS auditoria (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    tabla_afectada VARCHAR(50) NOT NULL,
    operacion VARCHAR(20) NOT NULL,
    id_registro BIGINT,
    usuario VARCHAR(50),
    detalles TEXT,
    fecha_operacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_tabla (tabla_afectada),
    INDEX idx_fecha (fecha_operacion)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================
-- Vista: vista_licencias_completas
-- Muestra información consolidada de licencias
-- =====================================================
CREATE OR REPLACE VIEW vista_licencias_completas AS
SELECT
    l.id AS licencia_id,
    l.numero_licencia,
    l.tipo_licencia,
    l.fecha_emision,
    l.fecha_vencimiento,
    l.activa,
    c.id AS conductor_id,
    c.cedula,
    CONCAT(c.nombres, ' ', c.apellidos) AS nombre_completo,
    c.fecha_nacimiento,
    c.tipo_sangre,
    c.telefono,
    c.email,
    p.id AS prueba_id,
    p.promedio AS promedio_prueba,
    p.aprobado AS prueba_aprobada,
    CASE
        WHEN l.activa = FALSE THEN 'INACTIVA'
        WHEN l.fecha_vencimiento < CURDATE() THEN 'VENCIDA'
        WHEN DATEDIFF(l.fecha_vencimiento, CURDATE()) < 30 THEN 'POR VENCER'
        ELSE 'VIGENTE'
        END AS estado_licencia
FROM licencias l
         INNER JOIN conductores c ON l.conductor_id = c.id
         LEFT JOIN pruebas_psicometricas p ON l.prueba_psicometrica_id = p.id;

-- =====================================================
-- Procedimiento almacenado: generar_numero_licencia
-- Genera un número único de licencia
-- =====================================================
DELIMITER //

CREATE PROCEDURE IF NOT EXISTS generar_numero_licencia(
    IN p_tipo_licencia VARCHAR(10),
    IN p_cedula VARCHAR(10),
    OUT p_numero_licencia VARCHAR(50)
)
BEGIN
    DECLARE v_tipo_corto VARCHAR(5);
    DECLARE v_anio VARCHAR(4);
    DECLARE v_ultimos_digitos VARCHAR(4);

    -- Extraer el tipo de licencia (quitar "TIPO_")
    SET v_tipo_corto = REPLACE(p_tipo_licencia, 'TIPO_', '');

    -- Obtener año actual
    SET v_anio = YEAR(CURDATE());

    -- Obtener últimos 4 dígitos de la cédula
    SET v_ultimos_digitos = RIGHT(p_cedula, 4);

    -- Generar número de licencia
    SET p_numero_licencia = CONCAT('EC-', v_tipo_corto, '-', v_anio, '-', v_ultimos_digitos);
END //

DELIMITER ;

-- =====================================================
-- Datos de prueba (opcional)
-- =====================================================

-- Insertar conductor de ejemplo
INSERT INTO conductores (cedula, nombres, apellidos, fecha_nacimiento, direccion, telefono, email, tipo_sangre, documentos_validados)
VALUES ('1234567890', 'JUAN CARLOS', 'PÉREZ GONZÁLEZ', '1990-05-15', 'Av. 6 de Diciembre y Patria', '0998765432', 'juan.perez@email.com', 'O+', TRUE);

-- Insertar prueba psicométrica de ejemplo
INSERT INTO pruebas_psicometricas (conductor_id, nota_reaccion, nota_atencion, nota_coordinacion, nota_percepcion, nota_psicologica, observaciones)
VALUES (1, 85.5, 90.0, 88.0, 92.5, 87.0, 'Prueba realizada satisfactoriamente');

-- Insertar licencia de ejemplo
INSERT INTO licencias (numero_licencia, conductor_id, tipo_licencia, fecha_emision, fecha_vencimiento, prueba_psicometrica_id)
VALUES ('EC-B-2025-7890', 1, 'TIPO_B', CURDATE(), DATE_ADD(CURDATE(), INTERVAL 5 YEAR), 1);

-- =====================================================
-- Fin del script
-- =====================================================
