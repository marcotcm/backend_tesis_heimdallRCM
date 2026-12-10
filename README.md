# Heimdall RCM — Backend API de Confiabilidad Industrial e IA Predictiva

![Python](https://img.shields.io/badge/Python-3.12-3776AB?logo=python&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-0.139-009688?logo=fastapi&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-Async%20SQLAlchemy%202.0-4169E1?logo=postgresql&logoColor=white)
![Supabase](https://img.shields.io/badge/Supabase-Auth%20%26%20JWT-3ECF8E?logo=supabase&logoColor=white)
![XGBoost](https://img.shields.io/badge/Machine%20Learning-XGBoost-EB5B00)
![Google Gemini](https://img.shields.io/badge/GenAI-Google%20Gemini%20SDK-8E75B2?logo=googlegemini&logoColor=white)

Backend RESTful y en tiempo real (WebSockets + Push) diseñado para la **Gestión de Activos Industriales, Mantenimiento Centrado en Confiabilidad (RCM) y Diagnóstico Predictivo Adaptativo**. Construido sobre **FastAPI**, **SQLAlchemy 2.0 Asíncrono**, **PostgreSQL / Supabase**, **XGBoost** y **Google Gemini**, alineado con los estándares internacionales **SAE JA1011**, **ISO 14224** e **ISO 10816-3**.

---

## Tabla de Contenidos

- [Características Principales](#-características-principales)
- [Arquitectura Híbrida del Sistema](#-arquitectura-híbrida-del-sistema)
- [Stack Tecnológico](#-stack-tecnológico)
- [Estructura del Proyecto](#-estructura-del-proyecto)
- [Requisitos Previos](#-requisitos-previos)
- [Instalación y Puesta en Marcha](#-instalación-y-puesta-en-marcha)
- [Variables de Entorno](#-variables-de-entorno)
- [Modelo de Machine Learning](#-modelo-de-machine-learning)
- [Seguridad y Control de Acceso (RBAC)](#-seguridad-y-control-de-acceso-rbac)
- [Referencia Completa de Endpoints](#-referencia-completa-de-endpoints)
- [Consideraciones para Producción](#-consideraciones-para-producción)

---

## Características Principales

- **Jerarquía Taxonómica (ISO 14224):** Clasificación estructurada en cuatro niveles (`planta` → `sistema` → `subsistema` → `componente`) con protección referencial ante bajas.
- **Gestión Integral de Activos:** Inventario maestro de equipos (`Rotativo`, `Estatico`, `Electrico`, `Instrumentacion`), control de horas/tiempo de uso, especificaciones técnicas dinámicas en `JSONB` e **importación/exportación masiva transaccional** en formatos `.xlsx` y `.csv`.
- **Telemetría y Disparo Reactivo en Segundo Plano:** Registro de temperatura, vibración (`mm/s` RMS), horas operativas y variables específicas de proceso (presiones, amperaje, caudal, RPM, nivel). Al detectar anomalías físicas o estadísticas, dispara alertas automáticas y análisis IA mediante `BackgroundTasks`.
- **Confiabilidad RCM, Criticidad y AMEF (SAE JA1011):** Evaluaciones de criticidad multicriterio (seguridad, ambiente, operación, costos y RPN) y estudios **FMEA / AMEF** completos (causas raíz, efectos, controles actuales y acciones recomendadas).
- **Ciclo Operativo Completo de Mantenimiento:** Administración de planes maestros (`Preventivo`, `Predictivo`, `Correctivo`, `Adaptativo (IA)`), despacho de **Órdenes de Trabajo** tipo Kanban (`Pendiente`, `En Proceso`, `Terminado`, `Cancelado`), bitácora de **Historial de Fallas** e **Historial Inmutable de Mantenimientos** con trazabilidad de repuestos y métricas de entrada/salida.
- **Motor Predictivo Híbrido de Dos Capas (ML + GenAI):**
  1. **Capa 1 — Estadística (XGBoost):** Clasificador multi-régimen (bombas, compresores y tanques) sobre 42 características temporales (medias móviles 12h, desviación estándar, deltas, historial de fallas y mantenimientos) que estima la probabilidad de falla en ventana de 48 horas y habilita un **Radar Global de Riesgo de Planta**.
  2. **Capa 2 — Cognitiva y Prescriptiva (Google Gemini + Contingencia Determinista):** Traduce las anomalías en diagnósticos de causa raíz y planes prescriptivos estructurados (tareas, repuestos, roles técnicos y protocolos HSE/LOTO), con motor de respaldo basado en datos reales si la API externa no responde.
- **Aprendizaje con Supervisión Experta (*Human-in-the-Loop*):** Bandeja de auditoría para aceptar o rechazar recomendaciones de IA y registrar correcciones técnicas humanas (`ai_corrections`) que retroalimentan futuros análisis.
- **Copiloto Conversacional Multimodal RCM (`/chatbot`):** Asistente técnico con contexto en vivo de PostgreSQL e inferencia ML, capaz de analizar fotografías de placas, rodamientos o espectros de vibración, diagnosticar activos por TAG y **crear Órdenes de Trabajo o Planes de Mantenimiento reales con 1 clic**.
- **Notificaciones Omnicanal en Tiempo Real:** Difusión simultánea mediante **WebSockets** (`/api/v1/notificaciones/ws`) para clientes web y **Expo Push Notifications** para dispositivos móviles Android/iOS, con limpieza automática de tokens inactivos (`DeviceNotRegistered`).

---

## Arquitectura Híbrida del Sistema

```mermaid
flowchart LR
    subgraph Clientes["Clientes"]
        Web["Panel Web RCM"]
        Mobile["App Móvil (Expo)"]
    end

    subgraph API["FastAPI Backend (/api/v1)"]
        Auth["Seguridad JWT & RBAC"]
        Core["Servicios RCM & CRUD Asíncrono"]
        BG["BackgroundTasks & Alertas"]
        WS["ConnectionManager WebSocket"]
    end

    subgraph IA["Motor Inteligente Heimdall"]
        ML["Capa 1: XGBoost Multi-Equipo (.pkl)"]
        LLM["Capa 2: Google Gemini + Cascada HA"]
        Fallback["Motor Determinista de Contingencia"]
        Copilot["Copiloto Multimodal RCM"]
    end

    subgraph Datos["Infraestructura & Persistencia"]
        PG[("PostgreSQL (Async Pool)")]
        SB["Supabase Auth"]
        Expo["Expo Push API"]
    end

    Web <-->|REST / WebSocket| API
    Mobile <-->|REST / WebSocket| API
    Auth <--> SB
    Core <--> PG
    Core --> BG
    BG --> ML
    ML --> LLM
    LLM -.->|Failover| Fallback
    Copilot <--> ML
    Copilot <--> LLM
    Copilot <--> PG
    BG --> WS
    BG --> Expo
    Expo --> Mobile
```

---

## Stack Tecnológico

| Capa | Tecnología | Propósito |
| --- | --- | --- |
| **Framework Web** | FastAPI `0.139` + Uvicorn `0.51` | API REST asíncrona, WebSockets y documentación OpenAPI automática |
| **ORM y Base de Datos** | SQLAlchemy `2.0` (`asyncpg`) + PostgreSQL | Persistencia asíncrona con *connection pooling* optimizado (`pool_pre_ping`) |
| **Autenticación** | Supabase Auth + `PyJWT` | Gestión de identidad, sesiones JWT y sincronización con `public.users` |
| **Machine Learning** | `XGBoost`, `scikit-learn`, `pandas`, `numpy`, `joblib` | Inferencia estadística de probabilidad de falla a 48h y ventanas móviles |
| **IA Generativa** | `google-genai` (Google Gemini SDK) | Diagnóstico cognitivo, generación prescriptiva de planes y chatbot multimodal |
| **Notificaciones** | FastAPI WebSockets + `httpx` (Expo Push API) | Alertas operativas instantáneas en web y dispositivos móviles |
| ** Reportes y Lotes** | `openpyxl` + `csv` | Importación transaccional y exportación de activos en Excel (`.xlsx`) y CSV |
| **Configuración** | `pydantic` `2.13` + `pydantic-settings` | Validación estricta de esquemas y variables de entorno |

---

## Estructura del Proyecto

```text
backend_tesis/
├── api/
│   └── v1/
│       ├── api.py                         # Enrutador maestro (/api/v1)
│       └── endpoints/                     # 17 controladores HTTP y WebSocket
├── core/
│   ├── config.py                          # Variables de entorno tipadas (Pydantic Settings)
│   └── security.py                        # Validación JWT de Supabase y guardas RBAC
├── crud/                                  # Capa de acceso a datos y consultas SQLAlchemy
├── db/
│   ├── schema.sql                         # Script DDL completo de PostgreSQL / Supabase (14 tablas)
│   ├── session.py                         # Motor asíncrono y pool de conexiones PostgreSQL
│   └── supabaseR.py                       # Cliente administrativo de Supabase
├── models/                                # 14 modelos ORM declarativos (SQLAlchemy 2.0)
├── schemas/                               # Contratos de entrada/salida y validaciones Pydantic
├── scripts/
│   └── train_ml_heimdall.py               # Pipeline reproducible de entrenamiento ML (XGBoost)
├── services/                              # Lógica de negocio, motor predictivo IA, chatbot y push
├── columnas_modelo.pkl                    # Vector de 42 características esperadas por el modelo ML
├── modelo_bomba_inyeccion.pkl             # Clasificador XGBoost multi-equipo preentrenado
├── plantilla_prueba_carga_equipos.csv     # Plantilla de ejemplo para carga masiva (/equipos/bulk)
├── .env.example                           # Plantilla segura de variables de entorno
├── .gitignore                             # Reglas de exclusión de Git
├── .dockerignore                          # Reglas de exclusión para contenedores
├── main.py                                # Punto de entrada FastAPI, middlewares y health checks
└── requirements.txt                       # Dependencias del proyecto
```

---

## Requisitos Previos

1. **Python 3.12+** instalado en el sistema.
2. **Proyecto en Supabase** (o instancia PostgreSQL 15+) con acceso mediante cadena `postgresql+asyncpg://...`.
3. **Esquema de Base de Datos inicializado:** Ejecutar el script [`db/schema.sql`](./db/schema.sql) en el editor SQL de Supabase para crear los tipos `ENUM`, las 14 tablas del dominio RCM, restricciones e índices.
4. **Clave de API de Google Gemini (`GEMINI_API_KEY`)** desde Google AI Studio para habilitar la capa cognitiva y el copiloto conversacional (en caso de ausencia o caída, el backend activa automáticamente el motor determinista de contingencia).

---

## Instalación y Puesta en Marcha

### 1. Clonar el repositorio

```bash
git clone https://github.com/marcotcm/backend_tesis.git
cd backend_tesis
```

### 2. Crear y activar el entorno virtual

**En Windows (PowerShell):**

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

**En Linux / macOS:**

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

### 3. Configurar variables de entorno

Copia el archivo de ejemplo `.env.example` a `.env` y completa tus credenciales:

```powershell
Copy-Item .env.example .env
```

### 4. Iniciar el servidor de desarrollo

```bash
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Una vez iniciado, tendrás disponibles:

| Recurso | URL Local | Descripción |
| --- | --- | --- |
| **Swagger UI** | `http://127.0.0.1:8000/docs` | Documentación interactiva y consola de pruebas OpenAPI |
| **ReDoc** | `http://127.0.0.1:8000/redoc` | Especificación técnica navegable de la API |
| **Health Básico** | `http://127.0.0.1:8000/` | Verificación rápida de estado y versión |
| **Health Integral** | `http://127.0.0.1:8000/health` | Sondeo en vivo de PostgreSQL (`SELECT 1`) y Supabase Admin |

---

## Variables de Entorno

Todas las variables se cargan desde `.env` en la raíz del proyecto (ver [`.env.example`](./.env.example)):

| Variable | Requerida | Descripción |
| --- | --- | --- |
| `DATABASE_URL` | Sí | Cadena de conexión asíncrona PostgreSQL (`postgresql+asyncpg://usuario:clave@host:5432/db`) |
| `SUPABASE_URL` | Sí | URL base del proyecto Supabase (`https://<project-ref>.supabase.co`) |
| `SUPABASE_ANON_KEY` | Sí | Clave pública anónima (`anon`) de Supabase |
| `SUPABASE_SERVICE_ROLE_KEY` | Sí | Clave administrativa (`service_role`) de Supabase (**uso exclusivo en backend**) |
| `SUPABASE_JWT_SECRET` | Sí | Secreto JWT del proyecto Supabase |
| `GEMINI_API_KEY` | Recomendada | API Key de Google Gemini para análisis cognitivo, planes IA y chatbot RCM |

> **Advertencia de Seguridad:** Nunca subas el archivo `.env` al repositorio ni expongas `SUPABASE_SERVICE_ROLE_KEY` o `GEMINI_API_KEY` en aplicaciones cliente.

---

## Modelo de Machine Learning

El repositorio incluye los artefactos listos para inferencia inmediata en producción:
- `modelo_bomba_inyeccion.pkl`: Clasificador `XGBClassifier` multi-régimen entrenado para **Bombas**, **Compresores** y **Tanques**.
- `columnas_modelo.pkl`: Definición ordenada de las **42 características** de entrada (variables físicas instantáneas, indicadores por categoría de activo, historial de fallas/mantenimientos y estadísticas móviles de 12 horas: media, desviación estándar y delta).

Si deseas regenerar el dataset sintético multi-régimen y reentrenar los artefactos `.pkl`:

```bash
python scripts/train_ml_heimdall.py
```

---

## Seguridad y Control de Acceso (RBAC)

La autenticación se gestiona mediante tokens **Bearer JWT** emitidos por Supabase Auth. El sistema define tres roles operativos en `public.users`:

| Rol | Identificador | Alcance Principal |
| --- | --- | --- |
| **Administrador** | `admin` | Control total de usuarios, purga administrativa de registros, auditoría global de notificaciones y tokens push |
| **Ingeniero RCM** | `rcm_engineer` | Gestión de activos, taxonomía, telemetría, FMEA, criticidad, órdenes de trabajo, análisis IA y correcciones expertas |
| **Auditor Técnico** | `technical_auditor` | Supervisión de personal, auditoría de fallas e historiales de mantenimiento, emisión de notificaciones globales |

Además, los perfiles validan formato de documento de identidad (`V-`, `E-`, `P-`), formato telefónico venezolano, mayoría de edad y turnos operativos (`daytime`, `nighttime`).

---

## Referencia Completa de Endpoints

Todas las rutas de negocio están versionadas bajo el prefijo **`/api/v1`**. Los listados soportan paginación mediante `skip` y `limit`.

### 1. Usuarios y Autenticación — `/api/v1/usuarios`

| Método | Ruta | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/registro` | Público | Registra credenciales en Supabase Auth y perfil técnico en PostgreSQL |
| `POST` | `/login` | Público | Inicia sesión y devuelve `access_token`, `refresh_token` y perfil |
| `POST` | `/refresh` | Público | Renueva sesión activa mediante `refresh_token` |
| `POST` | `/recuperar-contrasena` | Público | Envía correo de restablecimiento mediante Supabase Auth |
| `POST` | `/actualizar-contrasena` | Bearer Temporal | Actualiza la contraseña durante el flujo de recuperación |
| `GET` | `/me` | Autenticado | Retorna el perfil técnico del usuario en sesión |
| `GET` | `/` | `admin`, `technical_auditor` | Lista paginada del personal activo |
| `GET` | `/buscar?nombre=...` | Autenticado | Búsqueda parcial insensible a mayúsculas por nombre o apellido |
| `GET` | `/buscar-email?email=...` | Autenticado | Consulta perfil activo por correo institucional exacto |
| `GET` | `/{id}` | Autenticado | Obtiene ficha técnica de usuario por UUID |
| `PATCH` | `/{id}` | Propietario o `admin` | Actualiza datos del perfil (protege escalamiento de rol) |
| `DELETE` | `/{id}` | Propietario o `admin` | Baja lógica (`deleted_at`, `is_active=false`) y bloqueo en Supabase Auth |

### 2. Tokens Push Móviles — `/api/v1/usuarios`

| Método | Ruta | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/me/push-tokens` | JWT Verificado Supabase | Registra o reactiva el token Expo Push del dispositivo actual |
| `GET` | `/me/push-tokens` | JWT Verificado Supabase | Lista los tokens propios con sufijo enmascarado |
| `DELETE` | `/me/push-tokens` | JWT Verificado Supabase | Desvincula lógicamente el token del dispositivo |
| `GET` | `/push-tokens` | Exclusivo `admin` | Auditoría administrativa de todos los tokens registrados |

### 3. Taxonomía de Equipos (ISO 14224) — `/api/v1/taxonomia`

| Método | Ruta | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/` | Autenticado | Crea nodo jerárquico (`planta`, `sistema`, `subsistema`, `componente`) |
| `GET` | `/` | Autenticado | Lista categorías activas paginadas |
| `GET` | `/{id}` | Autenticado | Consulta detalle de una categoría |
| `PATCH` | `/{id}` | Autenticado | Actualiza nombre, nivel, padre o descripción |
| `DELETE` | `/{id}` | Autenticado | Baja lógica si no posee subcategorías ni equipos asociados |

### 4. Equipos e Importación Masiva — `/api/v1/equipos`

| Método | Ruta | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/` | Autenticado | Registra un activo validando taxonomía y unicidad de `tag_number` |
| `GET` | `/` | Autenticado | Lista equipos activos (filtrable por `taxonomy_id`) |
| `GET` | `/{id}` | Autenticado | Consulta ficha completa del activo |
| `PATCH` | `/{id}` | Autenticado | Actualiza atributos técnicos o estado operativo |
| `PATCH` | `/{id}/tiempo-uso` | Autenticado | Suma (`add`), resta (`subtract`) o fija (`set`) el tiempo de uso |
| `DELETE` | `/{id}` | Autenticado | Baja lógica conservando historial operativo y de IA |
| `POST` | `/bulk` | Autenticado | Importación masiva transaccional (todo o nada) desde `.csv` o `.xlsx` por `taxonomy_id` o `taxonomy_name` |
| `GET` | `/export` | Autenticado | Exporta equipos de una taxonomía en formato `xlsx` o `csv` (UTF-8 BOM) |

### 5. Telemetría y Métricas Operativas — `/api/v1/metricas`

| Método | Ruta | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/` | Autenticado | Registra lectura física y evalúa anomalías / IA predictiva en segundo plano |
| `GET` | `/` | Autenticado | Historial global paginado de mediciones en planta |
| `GET` | `/equipo/{equipment_id}` | Autenticado | Serie temporal de lecturas de un activo |
| `GET` | `/usuario/{user_id}` | Autenticado | Auditoría de mediciones registradas por un técnico |
| `GET` | `/buscar/fecha` | Autenticado | Filtra lecturas por ventana ISO 8601 (`fecha_inicio`, `fecha_fin`, `equipo_id`) |
| `GET` | `/{id}` | Autenticado | Detalle de una lectura individual |
| `PATCH` | `/{id}` | Autor o `admin` | Actualiza notas o métricas flexibles preservando lecturas primarias |
| `DELETE` | `/{id}` | Exclusivo `admin` | Purga física de una lectura errónea |

### 6. Planes de Mantenimiento — `/api/v1/mantenimientos`

| Método | Ruta | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/` | Público | Crea plan (`Preventivo`, `Predictivo`, `Correctivo`, `Adaptativo (IA)`) |
| `GET` | `/` | Público | Lista planes activos (filtrable por `equipment_id`) |
| `GET` | `/{id}` | Público | Consulta plan maestro por UUID |
| `PATCH` | `/{id}` | Público | Modifica frecuencia, tipo o descripción del plan |
| `DELETE` | `/{id}` | Público | Desactiva lógicamente el plan |

### 7. Órdenes de Trabajo — `/api/v1/ordenes`

| Método | Ruta | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/` | Autenticado | Emite orden de trabajo y notifica automáticamente al técnico asignado |
| `GET` | `/` | Autenticado | Lista global paginada de órdenes de trabajo |
| `GET` | `/estado/{status}` | Autenticado | Filtra por estado Kanban (`Pendiente`, `En Proceso`, `Terminado`, `Cancelado`) |
| `GET` | `/mantenimiento/{maintenance_id}` | Autenticado | Historial de órdenes derivadas de un plan maestro |
| `GET` | `/asignado/{user_id}` | Autenticado | Bandeja de órdenes asignadas a un técnico |
| `GET` | `/creado-por/{user_id}` | Autenticado | Órdenes emitidas por un planificador/supervisor |
| `GET` | `/{id}` | Autenticado | Detalle completo de una orden |
| `PATCH` | `/{id}` | Creador, Asignado o `admin` | Actualiza estado, tiempos reales y notas del técnico |
| `DELETE` | `/{id}` | Creador o `admin` | Anulación lógica (`Cancelado`), bloqueada si ya está `Terminado` |

### 8. Historial de Fallas — `/api/v1/fallas`

| Método | Ruta | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/` | Autenticado | Reporta avería funcional, modo de falla, severidad y `downtime_hours` |
| `GET` | `/` | Autenticado | Libro maestro paginado de fallas de planta |
| `GET` | `/equipo/{equipment_id}` | Autenticado | Expediente de fallas por activo |
| `GET` | `/reportado-por/{user_id}` | Autenticado | Incidentes reportados por un trabajador específico |
| `GET` | `/buscar/fecha` | Autenticado | Filtro temporal de averías por rango de fechas y equipo opcional |
| `GET` | `/{id}` | Autenticado | Detalle de un evento de falla |
| `PATCH` | `/{id}` | Informante, `admin` o `technical_auditor` | Actualiza tiempos de parada o detalles del reporte |
| `DELETE` | `/{id}` | Exclusivo `admin` | Eliminación física de reportes inválidos |

### 9. Historial de Mantenimientos Ejecutados — `/api/v1/historial-mantenimientos`

| Método | Ruta | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/` | Autenticado | Registra acta de ejecución, repuestos (`JSONB`), horas reales y métricas inicio/fin |
| `GET` | `/` | Autenticado | Bitácora global cronológica de intervenciones |
| `GET` | `/equipo/{equipment_id}` | Autenticado | Prontuario histórico de intervenciones de un equipo |
| `GET` | `/tecnico/{user_id}` | Autenticado | Intervenciones ejecutadas por un técnico |
| `GET` | `/orden-trabajo/{wo_id}` | Autenticado | Descargos técnicos asociados a una Orden de Trabajo |
| `GET` | `/falla/{failure_id}` | Autenticado | Correctivos ejecutados a raíz de una falla específica |
| `GET` | `/buscar/fecha` | Autenticado | Consulta por ventana de fechas y activo opcional |
| `GET` | `/{id}` | Autenticado | Consulta acta individual por UUID |
| `PATCH` | `/{id}` | Ejecutor, `admin` o `technical_auditor` | Ajuste auditado de notas o repuestos consumidos |
| `DELETE` | `/{id}` | Exclusivo `admin` | Purga administrativa del registro |

### 10. Criticidad y Análisis FMEA / AMEF — `/api/v1/criticidad` y `/api/v1/fmea`

| Método | Ruta Completa | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/api/v1/criticidad/` | Autenticado | Registra matriz de criticidad 1:1 del activo (`Alta`, `Media`, `Baja` y RPN) |
| `GET` | `/api/v1/criticidad/` | Autenticado | Lista evaluaciones (filtrable por `equipment_id`) |
| `GET` | `/api/v1/criticidad/{id}` | Autenticado | Consulta evaluación por UUID |
| `PATCH` | `/api/v1/criticidad/{id}` | Autenticado | Recalcula impactos y nivel de criticidad |
| `POST` | `/api/v1/fmea/` | Autenticado | Crea estudio AMEF con causas, efectos, controles y acciones recomendadas |
| `GET` | `/api/v1/fmea/` | Autenticado | Lista estudios AMEF (filtrable por `equipment_id`) |
| `GET` | `/api/v1/fmea/{id}` | Autenticado | Consulta estudio AMEF por UUID |
| `PATCH` | `/api/v1/fmea/{id}` | Autenticado | Actualiza estudio AMEF |

### 11. Motor Predictivo Híbrido IA — `/api/v1/ai-predictivo`

| Método | Ruta | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/analizar-equipo/{equipment_id}` | Autenticado | Ejecuta inferencia XGBoost + diagnóstico Gemini con failover automático, persiste si hay riesgo (`>= 40%` o anomalía) y notifica |
| `POST` | `/generar-plan/{equipment_id}` | Autenticado | Genera un plan prescriptivo estructurado a partir de un diagnóstico y lo envía a auditoría |
| `POST` | `/analizar-equipo-contingencia/{equipment_id}` | Autenticado | Ruta explícita de respaldo determinista usando telemetría real + ML |
| `POST` | `/generar-plan-contingencia/{equipment_id}` | Autenticado | Generación explícita de plan prescriptivo mediante motor de contingencia |
| `GET` | `/riesgo-planta` | Autenticado | **Radar Predictivo Global:** escanea todos los activos con XGBoost e identifica equipos próximos a fallar |
| `POST` | `/planes-planta` | Autenticado | Genera planes preventivos/predictivos en lote para todos los activos detectados en riesgo |

### 12. Auditoría de Recomendaciones y Correcciones IA — `/api/v1/recomendaciones` y `/api/v1/correcciones`

| Método | Ruta Completa | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/api/v1/recomendaciones/` | Autenticado | Registra recomendación manual o externa |
| `GET` | `/api/v1/recomendaciones/` | Autenticado | Lista recomendaciones generadas por IA |
| `GET` | `/api/v1/recomendaciones/{id}` | Autenticado | Consulta detalle de recomendación |
| `PATCH` | `/api/v1/recomendaciones/{id}` | Autenticado | Edita contenido o puntaje de confianza |
| `PATCH` | `/api/v1/recomendaciones/{id}/status` | Autenticado | Aprueba o rechaza (`Pendiente`, `Aceptada`, `Rechazada`) registrando auditor y fecha |
| `POST` | `/api/v1/correcciones/` | Autenticado | Registra retroalimentación experta humana sobre una recomendación resuelta |
| `GET` | `/api/v1/correcciones/` | Autenticado | Lista correcciones expertas registradas |
| `GET` | `/api/v1/correcciones/{id}` | Autenticado | Consulta corrección por UUID |
| `PATCH` | `/api/v1/correcciones/{id}` | Autenticado | Actualiza el criterio técnico de la corrección |

### 13. Copiloto Conversacional Multimodal RCM — `/api/v1/chatbot`

| Método | Ruta | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/chat` | Opcional (JWT) | Consulta técnica con inyección automática de telemetría PostgreSQL, criticidad, FMEA y riesgo ML |
| `POST` | `/chat-multimodal` | Opcional (JWT) | Diagnóstico multimodal con fotografía adjunta (`image/jpeg`, `image/png`, `image/webp`) |
| `POST` | `/crear-orden-trabajo` | Opcional (JWT) | Acción directa (1 clic) para crear una Orden de Trabajo real desde el chat |
| `POST` | `/crear-plan` | Opcional (JWT) | Acción directa (1 clic) para crear un Plan de Mantenimiento real desde el chat |
| `GET` | `/history/{session_id}` | Público | Recupera el historial conversacional de una sesión |
| `POST` | `/clear` | Público | Reinicia la memoria conversacional de una sesión |
| `GET` | `/quick-questions` | Público | Devuelve sugerencias rápidas sobre SAE JA1011, ISO 10816-3, AMEF y activos |

### 14. Notificaciones en Tiempo Real y Dashboard — `/api/v1/notificaciones` y `/api/v1/dashboard`

| Método / Proto | Ruta Completa | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/api/v1/notificaciones/` | `admin`, `technical_auditor` | Emite notificación manual en BD, WebSocket y Expo Push |
| `GET` | `/api/v1/notificaciones/me` | Autenticado | Lista notificaciones personales y globales del usuario activo |
| `GET` | `/api/v1/notificaciones/` | Exclusivo `admin` | Bitácora global de notificaciones emitidas |
| `PATCH` | `/api/v1/notificaciones/{id}/leer` | Autenticado | Marca una notificación como leída (`is_read = true`) |
| `DELETE` | `/api/v1/notificaciones/{id}` | Exclusivo `admin` | Elimina físicamente una notificación |
| `WS` | `/api/v1/notificaciones/ws` | WebSocket | Canal bidireccional en tiempo real (`new_alert`, `ai_analysis_ready`, `work_order_assigned`, `new_maintenance`) |
| `GET` | `/api/v1/dashboard/resumen` | Autenticado | KPIs consolidados de equipos, criticidad alta, órdenes activas/vencidas, fallas, downtime promedio y actividad reciente |

---

## Consideraciones para Producción

- **Orígenes CORS:** En [`main.py`](./main.py), `CORSMiddleware` permite `allow_origins=["*"]` para facilitar el desarrollo con clientes web y móviles Expo. En producción debe restringirse a los dominios oficiales del frontend.
- **Verificación de Firma JWT:** `verify_supabase_token` en [`core/security.py`](./core/security.py) delega la validación criptográfica cuando opera detrás de un API Gateway o utiliza `get_verified_current_user` para validación estricta contra Supabase Auth. En despliegues expuestos directamente a internet, se recomienda activar la validación de firma con `SUPABASE_JWT_SECRET` o JWKS.
- **Autenticación en Mantenimientos:** Los endpoints de `/api/v1/mantenimientos` se encuentran abiertos para integración ágil; si el entorno productivo lo requiere, basta con añadir `Depends(get_current_user)` al router correspondiente.
- **Pool de Conexiones:** [`db/session.py`](./db/session.py) implementa un pool asíncrono persistente (`pool_size=10`, `max_overflow=20`, `pool_recycle=1800`, `pool_pre_ping=True`) compatible con el *Transaction/Session Pooler* de Supabase.
